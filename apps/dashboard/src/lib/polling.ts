/**
 * Runs `task` on an interval, but only while the page is visible. Returns a
 * stop function; callers must invoke it on unmount so the timer never leaks.
 */
export function startVisiblePolling(
  task: () => void | Promise<void>,
  intervalMs: number,
  options: { isVisible?: () => boolean } = {},
): () => void {
  const isVisible = options.isVisible ?? (() => document.visibilityState === 'visible');
  const timer = setInterval(() => {
    if (isVisible()) void task();
  }, intervalMs);

  return () => clearInterval(timer);
}
