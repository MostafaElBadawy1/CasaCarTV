import OSLog
import WebKit

/// Types text into the page currently loaded in a web view.
///
/// CarPlay gives a page on the car screen neither touch nor a keyboard, so the phone types on its behalf.
@MainActor
struct WebPageTypist {
    enum Target: String {
        /// Only the field the page already has selected.
        case focusedField
        /// The selected field, otherwise the page's search box, otherwise its first text field.
        case anyField
    }

    private static let logger = Logger(subsystem: "com.mostafa.CarStreamTV", category: "WebPageTypist")

    func type(_ text: String, in webView: WKWebView, target: Target) async -> WebTypingResult {
        do {
            // Text travels as an argument, never as part of the script, so it can't run as code.
            let outcome = try await webView.callAsyncJavaScript(
                Self.script,
                arguments: ["text": text, "target": target.rawValue],
                contentWorld: .page
            ) as? String
            switch outcome {
            case "typed": return .typed
            case "password": return .passwordField
            default: return .noField
            }
        } catch {
            Self.logger.error("Typing failed: \(error.localizedDescription, privacy: .public)")
            return .noField
        }
    }

    private static let script = """
    const textTypes = ['text', 'search', 'email', 'url', 'tel', 'number'];
    const isPassword = el => el instanceof HTMLInputElement && el.type === 'password';
    const isEditable = el => !!el && !el.disabled && !el.readOnly && (
        el instanceof HTMLTextAreaElement || el.isContentEditable ||
        (el instanceof HTMLInputElement && textTypes.includes(el.type)));
    const isVisible = el => {
        const box = el.getBoundingClientRect();
        return box.width > 0 && box.height > 0 && getComputedStyle(el).visibility !== 'hidden';
    };

    const active = document.activeElement;
    if (isPassword(active)) return 'password';
    let field = isEditable(active) && active !== document.body ? active : null;
    if (!field && target === 'anyField') {
        const fields = Array.from(document.querySelectorAll('input, textarea, [contenteditable="true"]'))
            .filter(el => isEditable(el) && isVisible(el));
        field = fields.find(el => el.type === 'search' || el.getAttribute('role') === 'searchbox' ||
            /search|query|^q$/i.test(el.name || '')) || fields[0];
    }
    if (!field) return 'none';

    field.focus();
    if (field.isContentEditable) {
        document.execCommand('selectAll');
        document.execCommand('insertText', false, text);
    } else {
        // Frameworks such as React replace `value`; the prototype's setter is the one they listen to.
        const proto = field instanceof HTMLTextAreaElement ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype;
        Object.getOwnPropertyDescriptor(proto, 'value').set.call(field, text);
        field.dispatchEvent(new Event('input', { bubbles: true }));
        field.dispatchEvent(new Event('change', { bubbles: true }));
    }
    if (field instanceof HTMLInputElement) {
        const key = { key: 'Enter', code: 'Enter', keyCode: 13, which: 13, bubbles: true, cancelable: true };
        const pageLeftItToUs = field.dispatchEvent(new KeyboardEvent('keydown', key));
        field.dispatchEvent(new KeyboardEvent('keyup', key));
        if (pageLeftItToUs && field.form) field.form.requestSubmit();
    }
    return 'typed';
    """
}
