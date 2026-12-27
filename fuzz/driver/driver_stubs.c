/* Glue between the OCaml runtime, ppx_inline_test and libFuzzer. */

#define _GNU_SOURCE
#include <fcntl.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

#include <caml/alloc.h>
#include <caml/callback.h>
#include <caml/memory.h>
#include <caml/mlvalues.h>

#define COUNTERS 65536 /* INITIAL_AFL_AREA_SIZE in runtime/afl.c */

/* libFuzzer finds this array by its section name. */
__attribute__((section("__libfuzzer_extra_counters"), aligned(8), used))
static unsigned char counters[COUNTERS];
static unsigned char ignored_counters[COUNTERS];

extern unsigned char *caml_afl_area_ptr;
extern uintnat caml_afl_prev_loc;

extern int LLVMFuzzerRunDriver(int *argc, char ***argv,
                               int (*one_input)(const uint8_t *, size_t));
extern int __real_main(int argc, char **argv);

/* Libraries that --list searches: those linked into bin/ with quickcheck tests. */
static const char *const libraries[] = {"core", "core_fuzz_suite"};
#define LIBRARIES (sizeof libraries / sizeof *libraries)

static int fuzzer_argc;
static char **fuzzer_argv;
static int listing = 0;
static int real_stdout, real_stderr;

static void usage(FILE *out, const char *name) {
  fprintf(out,
          "usage: %s --list\n"
          "       %s --target=LIB:FILE:LINE [libFuzzer flags] [corpus dirs]\n"
          "       %s --target=LIB:FILE:LINE FILE   replay a saved input\n"
          "\n"
          "--list prints the targets. --target=... -help=1 lists libFuzzer's flags.\n"
          "See fuzz/README.md.\n",
          name, name, name);
}

static void silence(int fd) {
  int null = open("/dev/null", O_WRONLY | O_CLOEXEC);
  if (null < 0 || dup2(null, fd) < 0) {
    perror("core_fuzz: /dev/null");
    _exit(2);
  }
  close(null);
}

static int run_tests(char *exe, const char *library, char *location) {
  char *argv[] = {exe, "inline-test-runner", (char *)library, "-only-test",
                  location, NULL};
  int argc = 5;
  if (location == NULL) {
    argc = 3;
    argv[3] = NULL;
  }
  return __real_main(argc, argv);
}

static int list_targets(char *exe) {
  listing = 1;
  silence(STDOUT_FILENO);
  silence(STDERR_FILENO);
  /* A process runs the tests of one library only. */
  for (size_t i = 0; i < LIBRARIES; i++) {
    int status;
    pid_t pid = fork();
    if (pid == 0) return run_tests(exe, libraries[i], NULL);
    if (pid < 0 || waitpid(pid, &status, 0) < 0 || status != 0) {
      dprintf(real_stderr, "core_fuzz: listing %s failed\n", libraries[i]);
      return 2;
    }
  }
  return 0;
}

/* Linked with --wrap=main. ppx_inline_test reads its options from Sys.argv while
   modules initialise, so they must be in place before OCaml starts. */
int __wrap_main(int argc, char **argv) {
  static const char flag[] = "--target=";
  real_stdout = fcntl(STDOUT_FILENO, F_DUPFD_CLOEXEC, 3);
  real_stderr = fcntl(STDERR_FILENO, F_DUPFD_CLOEXEC, 3);
  fuzzer_argc = argc;
  fuzzer_argv = argv;
  for (int i = 1; i < argc; i++) {
    if (strcmp(argv[i], "--list") == 0) return list_targets(argv[0]);
    if (strcmp(argv[i], "--help") == 0) {
      usage(stdout, argv[0]);
      return 0;
    }
    if (strncmp(argv[i], flag, sizeof flag - 1) == 0) {
      /* Copy: libFuzzer passes argv on to its subprocesses. */
      char *library = strdup(argv[i] + sizeof flag - 1);
      char *location = strchr(library, ':');
      if (location == NULL) break;
      *location++ = '\0';
      return run_tests(argv[0], library, location);
    }
  }
  usage(stderr, argv[0]);
  return 2;
}

value core_fuzz_listing(value unit) {
  (void)unit;
  return Val_bool(listing);
}

value core_fuzz_print_target(value line) {
  dprintf(real_stdout, "%s\n", String_val(line));
  return Val_unit;
}

value core_fuzz_exit_now(value code) {
  _exit(Int_val(code));
}

value core_fuzz_set_coverage(value on) {
  caml_afl_area_ptr = Bool_val(on) ? counters : ignored_counters;
  caml_afl_prev_loc = 0;
  return Val_unit;
}

/* libFuzzer's handlers would otherwise run on whatever stack is current, which in
   OCaml 5 can be a small heap-allocated fiber. */
static void use_signal_stack(void) {
  static const int signals[] = {SIGALRM, SIGABRT, SIGBUS,  SIGFPE,  SIGILL,
                                SIGINT,  SIGTERM, SIGXFSZ, SIGUSR1, SIGUSR2};
  static char stack[256 * 1024];
  stack_t alt = {.ss_sp = stack, .ss_size = sizeof stack};
  sigaltstack(&alt, NULL);
  for (size_t i = 0; i < sizeof signals / sizeof *signals; i++) {
    struct sigaction action;
    if (sigaction(signals[i], NULL, &action) == 0 &&
        !(action.sa_flags & SA_ONSTACK)) {
      action.sa_flags |= SA_ONSTACK;
      sigaction(signals[i], &action, NULL);
    }
  }
}

static value run_one = Val_unit;

static int one_input(const uint8_t *data, size_t size) {
  static int first = 1;
  if (first) { /* libFuzzer has installed its handlers by now */
    first = 0;
    use_signal_stack();
  }
  value bytes = caml_alloc_initialized_string(size, (const char *)data);
  value ok = caml_callback_exn(run_one, bytes);
  /* The OCaml side has already printed the failure. Aborting makes libFuzzer
     save the input. */
  if (Is_exception_result(ok) || !Bool_val(ok)) abort();
  return 0;
}

value core_fuzz_start(value f) {
  CAMLparam1(f);
  run_one = f;
  caml_register_generational_global_root(&run_one);
  /* Undo ppx_expect's capture, and drop whatever the property prints. */
  silence(STDOUT_FILENO);
  dup2(real_stderr, STDERR_FILENO);
  exit(LLVMFuzzerRunDriver(&fuzzer_argc, &fuzzer_argv, one_input));
  CAMLreturn(Val_unit);
}
