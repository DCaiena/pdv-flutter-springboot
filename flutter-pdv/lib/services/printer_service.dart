import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_libserialport/flutter_libserialport.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/printer.dart';

class PrinterService {
  static const String _selectedPrinterKey = 'selected_printer';
  static const String _savedPrintersKey = 'saved_printers';
  
  bool _isConnected = false;
  Printer? _selectedPrinter;
  List<Printer> _savedPrinters = [];
  
  // Bluetooth
  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _writeCharacteristic;
  
  // Serial
  SerialPort? _serialPort;

  // Singleton
  static final PrinterService _instance = PrinterService._internal();
  factory PrinterService() => _instance;
  PrinterService._internal();

  // Getters
  Printer? get selectedPrinter => _selectedPrinter;
  List<Printer> get savedPrinters => List.unmodifiable(_savedPrinters);
  bool get isConnected => _isConnected;

  // Inicializar o serviço
  Future<void> initialize() async {
    debugPrint('🔄 Inicializando PrinterService...');
    await _loadSavedPrinters();
    await _loadSelectedPrinter();
    debugPrint('✅ PrinterService inicializado');
  }

  // Verificar e solicitar permissões
  Future<bool> _checkPermissions() async {
    debugPrint('🔍 Verificando permissões Bluetooth...');
    
    // Verificar permissões necessárias
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    bool allGranted = statuses.values.every(
      (status) => status == PermissionStatus.granted
    );

    debugPrint('📋 Permissões: $statuses');
    debugPrint(allGranted ? '✅ Todas as permissões concedidas' : '❌ Permissões faltando');
    
    return allGranted;
  }

  // Verificar se é dispositivo de impressora
  bool _isPrinterDevice(String? deviceName) {
    if (deviceName == null || deviceName.isEmpty) return false;
    
    // Lista de palavras-chave comuns em impressoras
    final printerKeywords = [
      'print', 'printer', 'thermal', 'receipt', 'pos', 'ticket',
      'tm-', 'rp-', 'ct-', 'sp-', 'mp-', 'ep-', 
      'star', 'epson', 'citizen', 'bixolon', 'hoin',
      'bluetooth printer', 'mini printer', 'portable printer',
      'xprinter', 'zjiang', 'goojprt', 'milestone',
      'impressora', 'termica', 'cupom', 'recibo'
    ];
    
    final lowerName = deviceName.toLowerCase();
    return printerKeywords.any((keyword) => lowerName.contains(keyword));
  }

  // Descobrir impressoras Bluetooth
  Future<List<Printer>> discoverBluetoothPrinters() async {
    debugPrint('🔍 Iniciando descoberta de impressoras Bluetooth...');
    
    try {
      // Verificar permissões
      bool hasPermissions = await _checkPermissions();
      if (!hasPermissions) {
        throw Exception('Permissões Bluetooth necessárias não concedidas');
      }

      // Verificar se Bluetooth está disponível
      bool isSupported = await FlutterBluePlus.isSupported;
      if (!isSupported) {
        throw Exception('Bluetooth não suportado neste dispositivo');
      }

      // Verificar se Bluetooth está ligado
      BluetoothAdapterState adapterState = await FlutterBluePlus.adapterState.first;
      if (adapterState != BluetoothAdapterState.on) {
        debugPrint('⚠️ Bluetooth está desligado, tentando ligar...');
        await FlutterBluePlus.turnOn();
        await Future.delayed(const Duration(seconds: 2));
      }

      List<Printer> foundPrinters = [];

      // Buscar dispositivos já pareados
      debugPrint('📱 Buscando dispositivos pareados...');
      List<BluetoothDevice> bondedDevices = await FlutterBluePlus.bondedDevices;
      
      for (BluetoothDevice device in bondedDevices) {
        if (_isPrinterDevice(device.platformName)) {
          debugPrint('🖨️ Dispositivo pareado encontrado: ${device.platformName} (${device.remoteId})');
          foundPrinters.add(Printer(
            name: device.platformName.isNotEmpty ? device.platformName : 'Impressora Bluetooth',
            address: device.remoteId.toString(),
            type: PrinterType.bluetooth,
            isConnected: device.isConnected,
          ));
        }
      }

      // Fazer scan para encontrar novos dispositivos
      debugPrint('🔍 Fazendo scan por novos dispositivos...');
      
      if (FlutterBluePlus.isScanningNow) {
        await FlutterBluePlus.stopScan();
      }

      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 10),
        androidUsesFineLocation: true,
      );

      await for (List<ScanResult> results in FlutterBluePlus.scanResults) {
        for (ScanResult result in results) {
          String deviceName = result.device.platformName;
          String deviceId = result.device.remoteId.toString();
          
          if (_isPrinterDevice(deviceName) && 
              !foundPrinters.any((p) => p.address == deviceId)) {
            debugPrint('🆕 Nova impressora encontrada: $deviceName ($deviceId)');
            foundPrinters.add(Printer(
              name: deviceName.isNotEmpty ? deviceName : 'Impressora Bluetooth',
              address: deviceId,
              type: PrinterType.bluetooth,
              isConnected: false,
            ));
          }
        }
        
        if (!FlutterBluePlus.isScanningNow) break;
      }

      // Adicionar impressora de teste POSITIVO sempre
      if (!foundPrinters.any((p) => p.address == 'POSITIVO')) {
        foundPrinters.add(Printer(
          name: 'POSITIVO (Mock)',
          address: 'POSITIVO',
          type: PrinterType.bluetooth,
          isConnected: false,
        ));
      }

      debugPrint('✅ Descoberta concluída: ${foundPrinters.length} impressoras encontradas');
      return foundPrinters;
      
    } catch (e) {
      debugPrint('❌ Erro na descoberta Bluetooth: $e');
      return [];
    }
  }

  // Descobrir impressoras Serial
  Future<List<Printer>> discoverSerialPrinters() async {
    debugPrint('🔌 Iniciando descoberta de impressoras Serial...');
    
    try {
      List<String> availablePorts = SerialPort.availablePorts;
      debugPrint('📋 Portas seriais disponíveis: $availablePorts');
      
      List<Printer> serialPrinters = [];
      
      for (String portName in availablePorts) {
        // Tentar obter informações da porta
        SerialPort port = SerialPort(portName);
        String? description = port.description;
        String? manufacturer = port.manufacturer;
        
        debugPrint('🔍 Analisando porta $portName:');
        debugPrint('   - Descrição: $description');
        debugPrint('   - Fabricante: $manufacturer');
        
        String deviceName = portName;
        
        // Melhorar o nome baseado nas informações disponíveis
        if (description != null && description.isNotEmpty) {
          deviceName = description;
        } else if (manufacturer != null && manufacturer.isNotEmpty) {
          deviceName = '$manufacturer - $portName';
        }
        
        // Verificar se pode ser uma impressora (POSITIVO ou termos relacionados)
        bool isPrinter = false;
        if (description != null || manufacturer != null) {
          String searchText = '${description ?? ''} ${manufacturer ?? ''}'.toLowerCase();
          isPrinter = searchText.contains('positivo') || 
                     searchText.contains('printer') || 
                     searchText.contains('serial') ||
                     searchText.contains('usb');
        }
        
        // Adicionar todas as portas, marcando as suspeitas como impressoras
        serialPrinters.add(Printer(
          name: isPrinter ? deviceName : '$deviceName (Porta Serial)',
          address: portName,
          type: PrinterType.serial,
          isConnected: false,
          serialPort: portName,
          baudRate: 9600, // Baud rate padrão para impressoras térmicas
        ));
        
        port.dispose(); // Limpar recursos
      }
      
      // Sempre adicionar uma entrada para POSITIVO se não foi detectada
      if (!serialPrinters.any((p) => p.name.toLowerCase().contains('positivo'))) {
        // Tentar adivinhar uma porta comum para POSITIVO
        String positivoPort = '/dev/ttyUSB0'; // Padrão Linux/macOS
        if (availablePorts.isNotEmpty) {
          positivoPort = availablePorts.first; // Usar primeira porta disponível
        }
        
        serialPrinters.add(Printer(
          name: 'POSITIVO (Serial)',
          address: positivoPort,
          type: PrinterType.serial,
          isConnected: false,
          serialPort: positivoPort,
          baudRate: 9600,
        ));
      }
      
      debugPrint('✅ Descoberta Serial concluída: ${serialPrinters.length} portas encontradas');
      return serialPrinters;
      
    } catch (e) {
      debugPrint('❌ Erro na descoberta Serial: $e');
      return [];
    }
  }

  // Descobrir todas as impressoras (Bluetooth + Serial)
  Future<List<Printer>> discoverAllPrinters() async {
    debugPrint('🔍 Descobrindo todas as impressoras (Bluetooth + Serial)...');
    
    List<Printer> allPrinters = [];
    
    // Descobrir Bluetooth
    try {
      List<Printer> bluetoothPrinters = await discoverBluetoothPrinters();
      allPrinters.addAll(bluetoothPrinters);
      debugPrint('📶 ${bluetoothPrinters.length} impressoras Bluetooth encontradas');
    } catch (e) {
      debugPrint('⚠️ Erro ao descobrir Bluetooth: $e');
    }
    
    // Descobrir Serial
    try {
      List<Printer> serialPrinters = await discoverSerialPrinters();
      allPrinters.addAll(serialPrinters);
      debugPrint('🔌 ${serialPrinters.length} portas Serial encontradas');
    } catch (e) {
      debugPrint('⚠️ Erro ao descobrir Serial: $e');
    }
    
    debugPrint('✅ Total: ${allPrinters.length} impressoras descobertas');
    return allPrinters;
  }

  // Conectar à impressora (Bluetooth ou Serial)
  Future<bool> connectToPrinter(Printer printer) async {
    debugPrint('🔗 Tentando conectar à impressora: ${printer.name} (${printer.type.displayName})');
    debugPrint('📍 Endereço/Porta: ${printer.address}');
    
    try {
      // Desconectar qualquer conexão anterior
      await disconnect();
      
      // Escolher método de conexão baseado no tipo
      switch (printer.type) {
        case PrinterType.bluetooth:
          return await _connectBluetooth(printer);
        case PrinterType.serial:
          return await _connectSerial(printer);
        default:
          throw Exception('Tipo de impressora não suportado: ${printer.type}');
      }
      
    } catch (e, stackTrace) {
      debugPrint('❌ ERRO ao conectar à impressora: $e');
      debugPrint('Stack trace: $stackTrace');
      _isConnected = false;
      return false;
    }
  }

  // Conectar via Bluetooth
  Future<bool> _connectBluetooth(Printer printer) async {
    debugPrint('📶 Conectando via Bluetooth...');
    
    try {
      // Se é impressora mock (POSITIVO), simular conexão
      if (printer.address == 'POSITIVO') {
        debugPrint('🎭 Conexão mock para impressora POSITIVO');
        await Future.delayed(const Duration(seconds: 1));
        _isConnected = true;
        _selectedPrinter = printer.copyWith(isConnected: true);
        await _saveSelectedPrinter();
        debugPrint('✅ Conectado à impressora mock POSITIVO');
        return true;
      }

      // Buscar dispositivo Bluetooth
      BluetoothDevice? device;
      
      debugPrint('🔍 Procurando dispositivo ${printer.address}...');
      
      // Primeiro, verificar nos dispositivos pareados
      List<BluetoothDevice> bondedDevices = await FlutterBluePlus.bondedDevices;
      debugPrint('📱 Verificando ${bondedDevices.length} dispositivos pareados...');
      
      for (BluetoothDevice bondedDevice in bondedDevices) {
        debugPrint('   - ${bondedDevice.platformName} (${bondedDevice.remoteId})');
        if (bondedDevice.remoteId.toString().toUpperCase() == printer.address.toUpperCase()) {
          device = bondedDevice;
          debugPrint('✅ Dispositivo encontrado nos pareados!');
          break;
        }
      }

      // Se não encontrou nos pareados, fazer scan
      if (device == null) {
        debugPrint('🔍 Dispositivo não encontrado nos pareados, fazendo scan ativo...');
        
        if (FlutterBluePlus.isScanningNow) {
          await FlutterBluePlus.stopScan();
        }

        await FlutterBluePlus.startScan(
          timeout: const Duration(seconds: 15),
          androidUsesFineLocation: true,
        );
        
        await for (List<ScanResult> results in FlutterBluePlus.scanResults) {
          for (ScanResult result in results) {
            debugPrint('📡 Scan encontrou: ${result.device.platformName} (${result.device.remoteId})');
            if (result.device.remoteId.toString().toUpperCase() == printer.address.toUpperCase()) {
              device = result.device;
              debugPrint('✅ Dispositivo encontrado no scan!');
              break;
            }
          }
          if (device != null || !FlutterBluePlus.isScanningNow) break;
        }
      }

      if (device == null) {
        throw Exception('❌ Dispositivo Bluetooth ${printer.address} não encontrado. Verifique se está ligado e pareado.');
      }

      debugPrint('🔗 Conectando ao dispositivo Bluetooth ${printer.address}...');
      
      // Verificar se já está conectado
      if (device.isConnected) {
        debugPrint('⚠️ Dispositivo já estava conectado, desconectando primeiro...');
        await device.disconnect();
        await Future.delayed(const Duration(seconds: 1));
      }
      
      await device.connect(
        timeout: const Duration(seconds: 15),
        autoConnect: false,
      );
      
      await Future.delayed(const Duration(seconds: 2));
      
      bool isDeviceConnected = device.isConnected;
      if (!isDeviceConnected) {
        throw Exception('❌ Falha ao conectar ao dispositivo ${printer.address}');
      }

      debugPrint('✅ Conectado! Descobrindo serviços...');
      List<BluetoothService> services = await device.discoverServices();
      debugPrint('🔍 Encontrados ${services.length} serviços');
      
      BluetoothCharacteristic? writeChar;
      
      for (BluetoothService service in services) {
        debugPrint('🔧 Serviço: ${service.uuid} (${service.characteristics.length} características)');
        
        for (BluetoothCharacteristic characteristic in service.characteristics) {
          debugPrint('   📡 Característica: ${characteristic.uuid}');
          debugPrint('      Properties: write=${characteristic.properties.write}, writeNoResponse=${characteristic.properties.writeWithoutResponse}');
          
          if (characteristic.properties.write || characteristic.properties.writeWithoutResponse) {
            writeChar = characteristic;
            debugPrint('✅ Característica de escrita encontrada!');
            
            if (service.uuid.toString().toLowerCase().contains('1101')) {
              debugPrint('🎯 Serial Port Profile detectado - usando preferencialmente');
              break;
            }
          }
        }
        
        if (writeChar != null && service.uuid.toString().toLowerCase().contains('1101')) {
          break;
        }
      }

      if (writeChar == null) {
        throw Exception('❌ Nenhuma característica de escrita encontrada na impressora');
      }

      if (writeChar.properties.notify) {
        try {
          await writeChar.setNotifyValue(true);
          debugPrint('🔔 Notificações habilitadas');
        } catch (e) {
          debugPrint('⚠️ Não foi possível habilitar notificações: $e');
        }
      }

      _connectedDevice = device;
      _writeCharacteristic = writeChar;
      _isConnected = true;
      _selectedPrinter = printer.copyWith(isConnected: true);
      await _saveSelectedPrinter();
      
      debugPrint('🎉 CONECTADO COM SUCESSO via Bluetooth: ${printer.name}');
      debugPrint('📋 Característica usada: ${writeChar.uuid}');
      
      return true;
      
    } catch (e) {
      debugPrint('❌ ERRO na conexão Bluetooth: $e');
      _isConnected = false;
      _connectedDevice = null;
      _writeCharacteristic = null;
      return false;
    }
  }

  // Conectar via Porta Serial
  Future<bool> _connectSerial(Printer printer) async {
    debugPrint('🔌 Conectando via Porta Serial...');
    
    try {
      String portName = printer.serialPort ?? printer.address;
      int baudRate = printer.baudRate;
      
      debugPrint('📍 Porta: $portName');
      debugPrint('⚡ Baud Rate: $baudRate');
      
      // Verificar se a porta existe
      List<String> availablePorts = SerialPort.availablePorts;
      if (!availablePorts.contains(portName)) {
        throw Exception('❌ Porta serial $portName não encontrada. Portas disponíveis: ${availablePorts.join(", ")}');
      }
      
      _serialPort = SerialPort(portName);
      
      SerialPortConfig config = SerialPortConfig();
      config.baudRate = baudRate;
      config.bits = 8;
      config.stopBits = 1;
      config.parity = SerialPortParity.none;
      config.setFlowControl(SerialPortFlowControl.none);
      
      _serialPort!.config = config;
      
      debugPrint('📋 Configuração da porta:');
      debugPrint('   - Baud Rate: ${config.baudRate}');
      debugPrint('   - Bits: ${config.bits}');
      debugPrint('   - Stop Bits: ${config.stopBits}');
      debugPrint('   - Paridade: ${config.parity}');
      
      debugPrint('🔓 Abrindo porta serial...');
      bool opened = _serialPort!.openReadWrite();
      
      if (!opened) {
        String error = SerialPort.lastError?.message ?? 'Erro desconhecido';
        throw Exception('❌ Falha ao abrir porta $portName: $error');
      }
      
      debugPrint('✅ Porta serial aberta com sucesso!');
      
      await Future.delayed(const Duration(milliseconds: 500));
      
      _isConnected = true;
      _selectedPrinter = printer.copyWith(isConnected: true);
      await _saveSelectedPrinter();
      
      debugPrint('🎉 CONECTADO COM SUCESSO via Serial: ${printer.name}');
      debugPrint('📋 Porta: $portName @ $baudRate baud');
      
      return true;
      
    } catch (e) {
      debugPrint('❌ ERRO na conexão Serial: $e');
      _isConnected = false;
      if (_serialPort != null) {
        try {
          _serialPort!.close();
        } catch (closeError) {
          debugPrint('⚠️ Erro ao fechar porta: $closeError');
        }
        _serialPort = null;
      }
      return false;
    }
  }

  // Desconectar impressora
  Future<void> disconnect() async {
    debugPrint('🔌 Desconectando impressora...');
    
    try {
      // Desconectar Bluetooth se conectado
      if (_connectedDevice != null) {
        debugPrint('📶 Desconectando Bluetooth...');
        try {
          await _connectedDevice!.disconnect();
        } catch (e) {
          debugPrint('⚠️ Erro ao desconectar Bluetooth: $e');
        }
        _connectedDevice = null;
        _writeCharacteristic = null;
      }
      
      // Fechar porta serial se aberta
      if (_serialPort != null) {
        debugPrint('🔌 Fechando porta serial...');
        try {
          _serialPort!.close();
        } catch (e) {
          debugPrint('⚠️ Erro ao fechar porta serial: $e');
        }
        _serialPort = null;
      }
      
      _isConnected = false;
      if (_selectedPrinter != null) {
        _selectedPrinter = _selectedPrinter!.copyWith(isConnected: false);
        await _saveSelectedPrinter();
      }
      
      debugPrint('✅ Desconectado com sucesso');
      
    } catch (e) {
      debugPrint('❌ Erro ao desconectar: $e');
    }
  }

  // Teste de impressão
  Future<bool> testPrint() async {
    debugPrint('🖨️ Iniciando teste de impressão...');
    
    try {
      if (!isConnected) {
        throw Exception('Impressora não conectada');
      }

      String testContent = _generateTestReceipt();
      bool success = await _sendToPrinter(testContent);
      
      if (success) {
        debugPrint('✅ Teste de impressão realizado com sucesso');
      } else {
        debugPrint('❌ Falha no teste de impressão');
      }
      
      return success;
      
    } catch (e) {
      debugPrint('❌ Erro no teste de impressão: $e');
      return false;
    }
  }

  // Enviar dados para impressora (Bluetooth ou Serial)
  Future<bool> _sendToPrinter(String content) async {
    debugPrint('📤 Iniciando envio de dados para impressora...');
    
    try {
      if (!_isConnected) {
        throw Exception('❌ Impressora não conectada');
      }

      // Se é impressora mock, simular envio
      if (_selectedPrinter?.address == 'POSITIVO') {
        debugPrint('🎭 Simulando envio para impressora mock POSITIVO');
        await Future.delayed(const Duration(milliseconds: 500));
        return true;
      }

      // Converter texto para bytes ESC/POS
      List<int> bytes = _encodeForThermalPrinter(content);
      debugPrint('📊 Dados convertidos: ${bytes.length} bytes');
      
      // Enviar baseado no tipo de conexão
      if (_selectedPrinter?.type == PrinterType.bluetooth) {
        return await _sendToPrinterBluetooth(bytes);
      } else if (_selectedPrinter?.type == PrinterType.serial) {
        return await _sendToPrinterSerial(bytes);
      } else {
        throw Exception('❌ Tipo de impressora não suportado');
      }
      
    } catch (e, stackTrace) {
      debugPrint('❌ ERRO CRÍTICO ao enviar dados: $e');
      debugPrint('Stack trace: $stackTrace');
      return false;
    }
  }

  // Enviar dados via Bluetooth
  Future<bool> _sendToPrinterBluetooth(List<int> bytes) async {
    debugPrint('📶 Enviando via Bluetooth...');
    
    try {
      if (_writeCharacteristic == null) {
        throw Exception('❌ Característica Bluetooth não disponível');
      }

      if (_connectedDevice == null || !_connectedDevice!.isConnected) {
        throw Exception('❌ Dispositivo Bluetooth desconectado');
      }

      int mtu = await _connectedDevice!.mtu.first;
      debugPrint('📡 MTU do dispositivo: $mtu bytes');
      
      int chunkSize = math.min(mtu - 3, 20);
      debugPrint('📦 Tamanho do chunk: $chunkSize bytes');

      int totalSent = 0;
      int totalChunks = (bytes.length / chunkSize).ceil();
      
      debugPrint('🚀 Enviando em $totalChunks chunks...');
      
      for (int i = 0; i < bytes.length; i += chunkSize) {
        int end = math.min(i + chunkSize, bytes.length);
        List<int> chunk = bytes.sublist(i, end);
        
        int chunkNumber = (i / chunkSize).floor() + 1;
        debugPrint('📤 Enviando chunk $chunkNumber/$totalChunks (${chunk.length} bytes)');
        
        try {
          if (_writeCharacteristic!.properties.writeWithoutResponse) {
            await _writeCharacteristic!.write(chunk, withoutResponse: true);
            debugPrint('✅ Chunk $chunkNumber enviado (sem resposta)');
          } 
          else if (_writeCharacteristic!.properties.write) {
            await _writeCharacteristic!.write(chunk, withoutResponse: false);
            debugPrint('✅ Chunk $chunkNumber enviado (com confirmação)');
          } 
          else {
            throw Exception('❌ Característica não suporta escrita');
          }
          
          totalSent += chunk.length;
          
          if (chunkNumber < totalChunks) {
            await Future.delayed(const Duration(milliseconds: 100));
          }
          
        } catch (e) {
          debugPrint('❌ Erro ao enviar chunk $chunkNumber: $e');
          throw Exception('Falha ao enviar dados (chunk $chunkNumber): $e');
        }
      }

      debugPrint('🎉 DADOS BLUETOOTH ENVIADOS: $totalSent/${bytes.length} bytes');
      
      await Future.delayed(const Duration(seconds: 3));
      
      if (!_connectedDevice!.isConnected) {
        debugPrint('⚠️ Conexão Bluetooth perdida após envio');
      } else {
        debugPrint('✅ Conexão Bluetooth mantida após envio');
      }
      
      try {
        debugPrint('🖨️ Enviando comando final de impressão...');
        List<int> finalCommands = [
          0x0A, 0x0D,
          0x1D, 0x56, 0x01,
          0x1B, 0x64, 0x05,
        ];
        
        await _writeCharacteristic!.write(finalCommands, withoutResponse: true);
        debugPrint('✅ Comando final enviado');
        
        await Future.delayed(const Duration(seconds: 2));
        
      } catch (e) {
        debugPrint('⚠️ Erro ao enviar comando final: $e');
      }
      
      return true;
      
    } catch (e) {
      debugPrint('❌ ERRO ao enviar via Bluetooth: $e');
      return false;
    }
  }

  // Enviar dados via Porta Serial
  Future<bool> _sendToPrinterSerial(List<int> bytes) async {
    debugPrint('🔌 Enviando via Porta Serial...');
    
    try {
      if (_serialPort == null) {
        throw Exception('❌ Porta serial não disponível');
      }

      debugPrint('📊 Enviando ${bytes.length} bytes via serial...');
      
      int bytesSent = _serialPort!.write(Uint8List.fromList(bytes));
      
      if (bytesSent != bytes.length) {
        throw Exception('❌ Falha ao enviar todos os dados. Enviados: $bytesSent/${bytes.length}');
      }
      
      debugPrint('✅ $bytesSent bytes enviados via serial');
      
      // Forçar flush dos dados
      try {
        _serialPort!.flush();
        debugPrint('✅ Dados foram forçados a sair do buffer');
      } catch (e) {
        debugPrint('⚠️ Não foi possível forçar flush dos dados: $e');
      }
      
      await Future.delayed(const Duration(seconds: 2));
      
      debugPrint('🎉 DADOS SERIAL ENVIADOS COM SUCESSO!');
      
      return true;
      
    } catch (e) {
      debugPrint('❌ ERRO ao enviar via Serial: $e');
      return false;
    }
  }

  // Codificar texto para impressora térmica
  List<int> _encodeForThermalPrinter(String content) {
    List<int> bytes = [];
    
    try {
      // Comandos de inicialização
      bytes.addAll([0x1B, 0x40]); // Reset
      bytes.addAll([0x1B, 0x21, 0x00]); // Reset font
      bytes.addAll([0x1D, 0x21, 0x00]); // Reset character size
      bytes.addAll([0x1B, 0x74, 0x13]); // Code page 850
      bytes.addAll([0x1B, 0x61, 0x01]); // Center alignment
      bytes.addAll([0x1B, 0x45, 0x01]); // Bold ON
      bytes.addAll([0x1D, 0x21, 0x11]); // Double size
      
      bytes.addAll("TESTE IMPRESSORA".codeUnits);
      bytes.addAll([0x0A, 0x0D]); // New line
      
      bytes.addAll([0x1B, 0x45, 0x00]); // Bold OFF
      bytes.addAll([0x1D, 0x21, 0x00]); // Normal size
      bytes.addAll([0x1B, 0x61, 0x00]); // Left alignment
      
      // Mapear caracteres especiais (CP850)
      Map<String, int> cp850Map = {
        'ã': 0xE3, 'á': 0xA0, 'à': 0x85, 'â': 0x83, 'ä': 0x84, 'å': 0x86,
        'é': 0x82, 'è': 0x8A, 'ê': 0x88, 'ë': 0x89,
        'í': 0xA1, 'ì': 0x8D, 'î': 0x8C, 'ï': 0x8B,
        'õ': 0xE4, 'ó': 0xA2, 'ò': 0x95, 'ô': 0x93, 'ö': 0x94,
        'ú': 0xA3, 'ù': 0x97, 'û': 0x96, 'ü': 0x81,
        'ç': 0x87, 'ñ': 0xA4,
        'Ã': 0xE2, 'Á': 0xB5, 'À': 0xB7, 'Â': 0xB6, 'Ä': 0x8E, 'Å': 0x8F,
        'É': 0x90, 'È': 0xD4, 'Ê': 0xD2, 'Ë': 0xD3,
        'Í': 0xD6, 'Ì': 0xDE, 'Î': 0xD7, 'Ï': 0xD8,
        'Õ': 0xE5, 'Ó': 0xE0, 'Ò': 0xE9, 'Ô': 0xE6, 'Ö': 0x99,
        'Ú': 0xE9, 'Ù': 0xEB, 'Û': 0xEA, 'Ü': 0x9A,
        'Ç': 0x80, 'Ñ': 0xA5,
      };
      
      for (int i = 0; i < content.length; i++) {
        String char = content[i];
        if (cp850Map.containsKey(char)) {
          bytes.add(cp850Map[char]!);
        } else if (char.codeUnitAt(0) <= 255) {
          bytes.add(char.codeUnitAt(0));
        } else {
          bytes.add(0x3F); // '?' para caracteres não suportados
        }
      }
      
      bytes.addAll([0x0A, 0x0D, 0x0A, 0x0D, 0x0A, 0x0D]);
      bytes.addAll([0x1D, 0x56, 0x01]); // Partial cut
      bytes.addAll([0x1B, 0x64, 0x03]); // Feed 3 lines
      
      debugPrint('📝 Encoded ${bytes.length} bytes para impressão');
      
      return bytes;
      
    } catch (e) {
      debugPrint('❌ Erro ao encodificar texto: $e');
      // Fallback básico
      List<int> fallback = [];
      fallback.addAll([0x1B, 0x40]); // Reset
      fallback.addAll([0x1B, 0x61, 0x01]); // Center
      fallback.addAll("TESTE IMPRESSORA".codeUnits);
      fallback.addAll([0x0A, 0x0D]);
      fallback.addAll(content.codeUnits.where((char) => char < 256));
      fallback.addAll([0x0A, 0x0D, 0x0A, 0x0D]);
      fallback.addAll([0x1D, 0x56, 0x01]); // Cut
      return fallback;
    }
  }

  // Gerar recibo de teste
  String _generateTestReceipt() {
    final now = DateTime.now();
    return '''
================================
        TESTE DE IMPRESSORA
================================

Data: ${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}
Hora: ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}

Impressora: ${_selectedPrinter?.name ?? 'Desconhecida'}
Endereco: ${_selectedPrinter?.address ?? 'N/A'}
Tipo: ${_selectedPrinter?.type.displayName ?? 'N/A'}

Este e um teste de impressao.
Se voce conseguir ler esta
mensagem, a impressora esta
funcionando corretamente!

Caracteres especiais:
aaaaaceeeeiiiooooouuuu
AAAAACEEEEIIIOOOOOUUUU

Numeros: 0123456789

Simbolos: !@#\$%&*()_+-={}[]

================================
        FIM DO TESTE
================================




''';
  }

  // Imprimir recibo personalizado
  Future<bool> printReceipt(String content) async {
    debugPrint('🖨️ Imprimindo recibo personalizado...');
    
    try {
      if (!isConnected) {
        throw Exception('Impressora não conectada');
      }

      if (_selectedPrinter?.address == 'POSITIVO') {
        debugPrint('🎭 Impressão mock para impressora POSITIVO');
        await Future.delayed(const Duration(milliseconds: 500));
        debugPrint('✅ Recibo mock impresso');
        return true;
      }

      bool success = await _sendToPrinter(content);
      
      if (success) {
        debugPrint('✅ Recibo impresso com sucesso');
      } else {
        debugPrint('❌ Falha na impressão do recibo');
      }
      
      return success;
      
    } catch (e) {
      debugPrint('❌ Erro ao imprimir recibo: $e');
      return false;
    }
  }

  // Salvar impressora
  Future<void> savePrinter(Printer printer) async {
    if (!_savedPrinters.any((p) => p.address == printer.address)) {
      _savedPrinters.add(printer);
      await _savePrinters();
      debugPrint('💾 Impressora salva: ${printer.name}');
    }
  }

  // Remover impressora salva
  Future<void> removeSavedPrinter(String address) async {
    _savedPrinters.removeWhere((p) => p.address == address);
    await _savePrinters();
    
    if (_selectedPrinter?.address == address) {
      _selectedPrinter = null;
      await _saveSelectedPrinter();
    }
    
    debugPrint('🗑️ Impressora removida: $address');
  }

  // Definir impressora selecionada
  Future<void> setSelectedPrinter(Printer printer) async {
    _selectedPrinter = printer;
    await _saveSelectedPrinter();
    await savePrinter(printer);
    debugPrint('✅ Impressora selecionada: ${printer.name}');
  }

  // Carregar impressoras salvas
  Future<void> _loadSavedPrinters() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final printersJson = prefs.getString(_savedPrintersKey);
      
      if (printersJson != null) {
        final List<dynamic> printersList = json.decode(printersJson);
        _savedPrinters = printersList
            .map((json) => Printer.fromJson(json))
            .toList();
        debugPrint('📚 ${_savedPrinters.length} impressoras salvas carregadas');
      }
    } catch (e) {
      debugPrint('❌ Erro ao carregar impressoras salvas: $e');
      _savedPrinters = [];
    }
  }

  // Salvar impressoras
  Future<void> _savePrinters() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final printersJson = json.encode(
        _savedPrinters.map((p) => p.toJson()).toList()
      );
      await prefs.setString(_savedPrintersKey, printersJson);
      debugPrint('💾 Impressoras salvas no SharedPreferences');
    } catch (e) {
      debugPrint('❌ Erro ao salvar impressoras: $e');
    }
  }

  // Carregar impressora selecionada
  Future<void> _loadSelectedPrinter() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final printerJson = prefs.getString(_selectedPrinterKey);
      
      if (printerJson != null) {
        _selectedPrinter = Printer.fromJson(json.decode(printerJson));
        debugPrint('📌 Impressora selecionada carregada: ${_selectedPrinter?.name}');
      }
    } catch (e) {
      debugPrint('❌ Erro ao carregar impressora selecionada: $e');
    }
  }

  // Salvar impressora selecionada
  Future<void> _saveSelectedPrinter() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      if (_selectedPrinter != null) {
        final printerJson = json.encode(_selectedPrinter!.toJson());
        await prefs.setString(_selectedPrinterKey, printerJson);
        debugPrint('💾 Impressora selecionada salva: ${_selectedPrinter?.name}');
      } else {
        await prefs.remove(_selectedPrinterKey);
        debugPrint('🗑️ Seleção de impressora removida');
      }
    } catch (e) {
      debugPrint('❌ Erro ao salvar impressora selecionada: $e');
    }
  }

  // Verificar status do Bluetooth
  Future<bool> isBluetoothEnabled() async {
    try {
      BluetoothAdapterState state = await FlutterBluePlus.adapterState.first;
      bool isEnabled = state == BluetoothAdapterState.on;
      debugPrint('📡 Bluetooth enabled: $isEnabled');
      return isEnabled;
    } catch (e) {
      debugPrint('❌ Erro ao verificar Bluetooth: $e');
      return false;
    }
  }

  // Solicitar habilitação do Bluetooth
  Future<bool> requestBluetoothEnable() async {
    try {
      debugPrint('🔄 Solicitando habilitação do Bluetooth...');
      await FlutterBluePlus.turnOn();
      
      await Future.delayed(const Duration(seconds: 2));
      
      bool isEnabled = await isBluetoothEnabled();
      debugPrint(isEnabled ? '✅ Bluetooth habilitado' : '❌ Falha ao habilitar Bluetooth');
      
      return isEnabled;
    } catch (e) {
      debugPrint('❌ Erro ao solicitar habilitação do Bluetooth: $e');
      return false;
    }
  }
}