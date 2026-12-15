class Message {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final String? image; // base64, utilisé à l'étape suivante
  final int ts;

  const Message({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.ts,
    this.image,
  });

  factory Message.fromMap(String id, Map m) => Message(
    id: id,
    senderId: (m['senderId'] ?? '') as String,
    senderName: (m['senderName'] ?? '') as String,
    text: (m['text'] ?? '') as String,
    image: m['image'] as String?,
    ts: (m['ts'] ?? 0) as int,
  );
}
