/// Whether the chat with the administration is on screen, so a reply
/// notification can skip the banner and just refresh the open thread.
abstract final class ChatPresence {
  static bool isOpen = false;

  /// Set by the open chat: fetches new messages right away.
  static void Function()? refreshNow;
}
