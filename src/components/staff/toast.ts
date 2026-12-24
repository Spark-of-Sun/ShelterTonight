export type ToastAction = { label: string; run: () => void };
export type ToastItem = { kind: 'ok' | 'warn' | 'bad'; text: string; action?: ToastAction; sticky?: boolean };

/** Shows a toast from any island. */
export function toast(t: ToastItem) {
  window.dispatchEvent(new CustomEvent('ss-toast', { detail: t }));
}
