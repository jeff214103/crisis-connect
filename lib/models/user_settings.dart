enum ContactType { email, sms, whatsapp, telegram, signal }

class ContactChannel {
  ContactType type;
  String value;

  ContactChannel({required this.type, required this.value});

  Map<String, dynamic> toJson() {
    return {'type': type.index, 'value': value};
  }

  factory ContactChannel.fromJson(Map<String, dynamic> json) {
    return ContactChannel(
      type: ContactType.values[json['type']],
      value: json['value'],
    );
  }
}

class Recipient {
  String name;
  List<ContactChannel> channels;

  Recipient({required this.name, required this.channels});

  Map<String, dynamic> toJson() {
    return {'name': name, 'channels': channels.map((c) => c.toJson()).toList()};
  }

  factory Recipient.fromJson(Map<String, dynamic> json) {
    return Recipient(
      name: json['name'],
      channels: (json['channels'] as List)
          .map((c) => ContactChannel.fromJson(c))
          .toList(),
    );
  }
}

class UserSettings {
  String name;
  List<Recipient> recipients;

  UserSettings({required this.name, required this.recipients});

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'recipients': recipients.map((r) => r.toJson()).toList(),
    };
  }

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      name: json['name'],
      recipients: (json['recipients'] as List)
          .map((r) => Recipient.fromJson(r))
          .toList(),
    );
  }

  // Empty state
  factory UserSettings.empty() {
    return UserSettings(name: '', recipients: []);
  }
}
