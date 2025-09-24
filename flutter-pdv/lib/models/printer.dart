class Printer {
  final String name;
  final String address;
  final bool isConnected;
  final PrinterType type;
  final String? alias;
  final String? serialPort; // Para impressoras seriais (ex: COM3, /dev/ttyUSB0)
  final int baudRate; // Velocidade da porta serial (padrão 9600)

  const Printer({
    required this.name,
    required this.address,
    this.isConnected = false,
    required this.type,
    this.alias,
    this.serialPort,
    this.baudRate = 9600,
  });

  factory Printer.fromJson(Map<String, dynamic> json) {
    return Printer(
      name: json['name'],
      address: json['address'],
      isConnected: json['isConnected'] ?? false,
      type: PrinterType.values[json['type'] ?? 0],
      alias: json['alias'],
      serialPort: json['serialPort'],
      baudRate: json['baudRate'] ?? 9600,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'address': address,
      'isConnected': isConnected,
      'type': type.index,
      'alias': alias,
      'serialPort': serialPort,
      'baudRate': baudRate,
    };
  }

  Printer copyWith({
    String? name,
    String? address,
    bool? isConnected,
    PrinterType? type,
    String? alias,
    String? serialPort,
    int? baudRate,
  }) {
    return Printer(
      name: name ?? this.name,
      address: address ?? this.address,
      isConnected: isConnected ?? this.isConnected,
      type: type ?? this.type,
      alias: alias ?? this.alias,
      serialPort: serialPort ?? this.serialPort,
      baudRate: baudRate ?? this.baudRate,
    );
  }

  @override
  String toString() {
    return 'Printer(name: $name, address: $address, isConnected: $isConnected, type: $type, alias: $alias, serialPort: $serialPort, baudRate: $baudRate)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Printer &&
        other.name == name &&
        other.address == address &&
        other.isConnected == isConnected &&
        other.type == type &&
        other.alias == alias &&
        other.serialPort == serialPort &&
        other.baudRate == baudRate;
  }

  @override
  int get hashCode {
    return name.hashCode ^
        address.hashCode ^
        isConnected.hashCode ^
        type.hashCode ^
        alias.hashCode ^
        serialPort.hashCode ^
        baudRate.hashCode;
  }
}

enum PrinterType {
  bluetooth,
  serial,
  usb,
  network,
}

extension PrinterTypeExtension on PrinterType {
  String get displayName {
    switch (this) {
      case PrinterType.bluetooth:
        return 'Bluetooth';
      case PrinterType.serial:
        return 'Porta Serial';
      case PrinterType.usb:
        return 'USB';
      case PrinterType.network:
        return 'Rede';
    }
  }
}