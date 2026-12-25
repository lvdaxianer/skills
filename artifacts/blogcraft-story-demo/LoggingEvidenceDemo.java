import java.io.PrintWriter;
import java.io.StringWriter;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.Executor;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

public class LoggingEvidenceDemo {
    private static final ThreadLocal<Map<String, String>> MDC = new ThreadLocal<>();

    public static void main(String[] args) throws Exception {
        System.out.println("[1] message-only log");
        RuntimeException root = captureRootFailure();
        System.out.println("failed: " + root.getMessage());
        System.out.println();

        System.out.println("[2] wrapper without cause (upstream sees wrapper stack only)");
        RuntimeException noCause = wrapWithoutCause(root);
        System.out.println("top line: " + firstLine(noCause));
        System.out.println("has Caused by: " + stackOf(noCause).contains("Caused by:"));
        System.out.println();

        System.out.println("[3] wrapper with cause (upstream stack includes original cause)");
        RuntimeException withCause = new RuntimeException("order create failed", root);
        System.out.println("top line: " + firstLine(withCause));
        System.out.println("has Caused by: " + stackOf(withCause).contains("Caused by:"));
        System.out.println("cause line: " + causeLine(withCause));
        System.out.println();

        System.out.println("[4] ThreadLocal on reused pool worker without propagation/clear");
        ExecutorService pool = Executors.newSingleThreadExecutor();
        try {
            Future<Map<String, String>> cleanWorker = pool.submit(MDC::get);
            Map<String, String> initial = cleanWorker.get();
            System.out.println("fresh worker initial mdc: " + (initial == null ? null : initial.get("traceId")));

            pool.submit(() -> {
                MDC.set(Map.of("traceId", "trace-A"));
                return null;
            }).get();

            Future<String> leaked = pool.submit(() -> "order-B worker sees traceId=" + MDC.get().get("traceId"));
            System.out.println("order-A leaked trace-A; " + leaked.get());
        } finally {
            pool.submit(() -> {
                MDC.remove();
                return null;
            }).get();
            pool.shutdown();
        }
        System.out.println();

        System.out.println("[5] submitter snapshot + worker restore/clear (decorator pattern)");
        ExecutorService rawPool = Executors.newSingleThreadExecutor();
        try {
            rawPool.submit(() -> {
                MDC.set(Map.of("traceId", "stale-from-previous-task"));
                return null;
            }).get();

            Executor mdcExecutor = command -> {
                Map<String, String> ctx = MDC.get() == null ? null : new HashMap<>(MDC.get());
                rawPool.submit(() -> {
                    Map<String, String> previous = MDC.get();
                    if (ctx != null) {
                        MDC.set(new HashMap<>(ctx));
                    } else {
                        MDC.remove();
                    }
                    try {
                        command.run();
                    } finally {
                        if (previous != null) {
                            MDC.set(previous);
                        } else {
                            MDC.remove();
                        }
                    }
                });
            };

            MDC.set(Map.of("traceId", "trace-A"));
            submitAndAwait(mdcExecutor, rawPool, () -> System.out.println("task A(order-A) -> mdc=" + MDC.get().get("traceId")));
            MDC.set(Map.of("traceId", "trace-B"));
            submitAndAwait(mdcExecutor, rawPool, () -> System.out.println("task B(order-B) -> mdc=" + MDC.get().get("traceId")));
            MDC.remove();

            submitAndAwait(mdcExecutor, rawPool, () -> System.out.println("clean caller task sees clean worker -> mdc=" + MDC.get()));
        } finally {
            rawPool.shutdown();
        }
    }

    private static RuntimeException captureRootFailure() {
        try {
            callStore();
            throw new IllegalStateException("unreachable");
        } catch (RuntimeException e) {
            return e;
        }
    }

    private static void callStore() {
        throw new IllegalStateException("simulated-store-timeout");
    }

    private static RuntimeException wrapWithoutCause(RuntimeException e) {
        return new RuntimeException("order create failed");
    }

    private static String firstLine(Throwable t) {
        return stackOf(t).lines().findFirst().orElse("");
    }

    private static String causeLine(Throwable t) {
        return stackOf(t).lines().filter(l -> l.startsWith("Caused by:")).findFirst().orElse("");
    }

    private static String stackOf(Throwable t) {
        StringWriter sw = new StringWriter();
        t.printStackTrace(new PrintWriter(sw));
        return sw.toString();
    }

    private static void submitAndAwait(Executor executor, ExecutorService rawPool, Runnable task) throws Exception {
        executor.execute(task);
        rawPool.submit(() -> null).get();
    }
}
