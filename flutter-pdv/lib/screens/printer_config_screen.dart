import 'package:flutter/material.dart';
import 'dart:developer' as developer;
import 'package:flutter_libserialport/flutter_libserialport.dart';
import '../models/printer.dart';
import '../services/printer_service.dart';

class PrinterConfigScreen extends StatefulWidget {
  const PrinterConfigScreen({super.key});

  @override
  State<PrinterConfigScreen> createState() => _PrinterConfigScreenState();
}

class _PrinterConfigScreenState extends State<PrinterConfigScreen> {
  final PrinterService _printerService = PrinterService();
  List<Printer> _discoveredPrinters = [];
  bool _isScanning = false;
  bool _isConnecting = false;
  bool _isTesting = false;
  bool _isDiagnosing = false;
  String? _statusMessage;

  // Função para logs personalizados (tipo console.log)
  void _log(String message, {String level = 'INFO', String? error}) {
    final timestamp = DateTime.now().toIso8601String();
    final logMessage = '[$level] $message';
    
    // Log no console do Flutter (visível no debug console)
    developer.log(
      logMessage,
      name: 'PrinterConfig',
      time: DateTime.now(),
      level: level == 'ERROR' ? 1000 : level == 'WARNING' ? 900 : 800,
      error: error,
    );
    
    // Também mostra no print normal para facilitar visualização
    print('🖨️ [$timestamp] $logMessage');
    if (error != null) {
      print('❌ Error details: $error');
    }
  }

  @override
  void initState() {
    super.initState();
    _log('PrinterConfigScreen initialized');
    _initializePrinterService();
  }

  Future<void> _initializePrinterService() async {
    _log('Starting printer service initialization...');
    try {
      await _printerService.initialize();
      _log('Printer service initialized successfully');
      setState(() {});
    } catch (e) {
      _log('Failed to initialize printer service', level: 'ERROR', error: e.toString());
    }
  }

  Future<void> _scanForPrinters() async {
    setState(() {
      _isScanning = true;
      _statusMessage = 'Procurando impressoras...';
    });

    try {
      // Verificar se Bluetooth está habilitado
      bool isEnabled = await _printerService.isBluetoothEnabled();
      if (!isEnabled) {
        bool enableRequested = await _printerService.requestBluetoothEnable();
        if (!enableRequested) {
          throw Exception('Bluetooth é necessário para descobrir impressoras');
        }
      }

      final printers = await _printerService.discoverAllPrinters();
      setState(() {
        _discoveredPrinters = printers;
        _statusMessage = printers.isEmpty 
            ? 'Nenhuma impressora encontrada'
            : '${printers.length} impressora(s) encontrada(s) (Bluetooth + Serial)';
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Erro ao procurar impressoras: $e';
      });
      _showErrorDialog('Erro', e.toString());
    } finally {
      setState(() {
        _isScanning = false;
      });
    }
  }

  Future<void> _connectToPrinter(Printer printer) async {
    setState(() {
      _isConnecting = true;
      _statusMessage = 'Conectando à ${printer.name}...';
    });

    try {
      bool success = await _printerService.connectToPrinter(printer);
      
      if (success) {
        await _printerService.setSelectedPrinter(printer);
        setState(() {
          _statusMessage = 'Conectado à ${printer.name}';
        });
        _showSuccessDialog('Sucesso', 'Conectado à impressora ${printer.name}');
      } else {
        throw Exception('Falha na conexão');
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Erro ao conectar: $e';
      });
      _showErrorDialog('Erro de Conexão', e.toString());
    } finally {
      setState(() {
        _isConnecting = false;
      });
    }
  }

  Future<void> _testThermalPrinter() async {
    _log('🔥 === INICIANDO TESTE DE IMPRESSORA TÉRMICA ===');
    
    setState(() {
      _isTesting = true;
      _statusMessage = 'Testando impressora térmica...';
    });

    try {
      // Criar impressora com MAC específico
      const targetPrinter = Printer(
        name: 'Impressora Térmica',
        address: '5A:4A:1A:7F:5B:3D',
        type: PrinterType.bluetooth,
      );
      
      _log('🎯 Testando impressora térmica específica:');
      _log('   - MAC: ${targetPrinter.address}');
      
      // Conectar à impressora
      _log('🔗 Conectando à impressora térmica...');
      bool connected = await _printerService.connectToPrinter(targetPrinter);
      _log('🔗 Conexão: $connected');
      
      if (connected) {
        await _printerService.setSelectedPrinter(targetPrinter);
        _log('✅ Impressora térmica conectada e selecionada');
        
        // Aguardar estabilização
        await Future.delayed(const Duration(seconds: 2));
        
        // Executar teste com conteúdo específico para impressora térmica
        _log('🖨️ Enviando dados específicos para impressora térmica...');
        bool success = await _printerService.testPrint();
        _log('🖨️ Resultado do teste térmica: $success');
        
        if (success) {
          setState(() {
            _statusMessage = 'Teste enviado para impressora térmica! Verifique se imprimiu.';
          });
          _log('✅ TESTE TÉRMICA CONCLUÍDO COM SUCESSO!');
          
          _showSuccessDialog('Teste Térmica Enviado', 
              'Teste específico enviado para impressora térmica ${targetPrinter.address}.\n\nSe não imprimiu, verifique:\n• Se a impressora está ligada\n• Se o papel está inserido\n• Se não há papel atolado\n• Se a impressora é compatível com ESC/POS');
        } else {
          throw Exception('Falha no teste da impressora térmica');
        }
      } else {
        throw Exception('Não foi possível conectar à impressora térmica ${targetPrinter.address}');
      }
    } catch (e) {
      _log('❌ ERRO NO TESTE TÉRMICA:', level: 'ERROR', error: e.toString());
      setState(() {
        _statusMessage = 'Erro no teste térmica: $e';
      });
      _showErrorDialog('Erro no Teste Térmica', e.toString());
    } finally {
      setState(() {
        _isTesting = false;
      });
      _log('🏁 === TESTE DE IMPRESSORA TÉRMICA FINALIZADO ===');
    }
  }

  Future<void> _diagnosticTest() async {
    _log('🔧 === INICIANDO DIAGNÓSTICO AVANÇADO ===');
    
    setState(() {
      _isDiagnosing = true;
      _statusMessage = 'Executando diagnóstico avançado...';
    });

    try {
      const targetMac = '5A:4A:1A:7F:5B:3D';
      
      _log('🔍 DIAGNÓSTICO BLUETOOTH');
      bool bluetoothEnabled = await _printerService.isBluetoothEnabled();
      _log('📶 Bluetooth habilitado: $bluetoothEnabled');
      
      _log('🔍 DIAGNÓSTICO SCAN');
      List<Printer> printers = await _printerService.discoverAllPrinters();
      _log('📡 Impressoras encontradas: ${printers.length}');
      
      bool targetFound = false;
      for (var printer in printers) {
        _log('   - ${printer.name} (${printer.address})');
        if (printer.address.toUpperCase() == targetMac.toUpperCase()) {
          targetFound = true;
          _log('✅ IMPRESSORA ALVO ENCONTRADA!');
        }
      }
      
      if (!targetFound) {
        _log('⚠️ Impressora $targetMac NÃO encontrada no scan');
      }
      
      _log('🔍 DIAGNÓSTICO CONEXÃO');
      const targetPrinter = Printer(
        name: 'Diagnóstico',
        address: targetMac,
        type: PrinterType.bluetooth,
      );
      
      bool connected = await _printerService.connectToPrinter(targetPrinter);
      _log('🔗 Conexão bem-sucedida: $connected');
      
      String diagnosticResult = '''
DIAGNÓSTICO COMPLETO:

✅ Bluetooth: ${bluetoothEnabled ? 'OK' : 'ERRO'}
✅ Scan: ${printers.length} dispositivos encontrados
${targetFound ? '✅' : '❌'} Impressora $targetMac: ${targetFound ? 'ENCONTRADA' : 'NÃO ENCONTRADA'}
${connected ? '✅' : '❌'} Conexão: ${connected ? 'SUCESSO' : 'FALHA'}

${!targetFound ? 'PROBLEMA: Impressora não foi encontrada no scan.\nVerifique se está ligada e pareada.' : ''}
${!connected ? 'PROBLEMA: Não foi possível conectar.\nVerifique se a impressora está disponível.' : ''}

DICAS:
• Mantenha a impressora próxima (máx 10m)
• Certifique-se que não está conectada a outro app
• Tente desligar e ligar a impressora
• Verifique se o Bluetooth do celular está funcionando
''';
        
      setState(() {
        _statusMessage = 'Diagnóstico concluído! Verifique os detalhes.';
      });
      
      _showSuccessDialog('Diagnóstico Completo', diagnosticResult);
      
    } catch (e) {
      _log('❌ ERRO NO DIAGNÓSTICO:', level: 'ERROR', error: e.toString());
      setState(() {
        _statusMessage = 'Erro no diagnóstico: $e';
      });
      _showErrorDialog('Erro no Diagnóstico', e.toString());
    } finally {
      setState(() {
        _isDiagnosing = false;
      });
      _log('🏁 === DIAGNÓSTICO AVANÇADO FINALIZADO ===');
    }
  }

  Future<void> _disconnectPrinter() async {
    await _printerService.disconnect();
    setState(() {
      _statusMessage = 'Impressora desconectada';
    });
  }

  Future<void> _testPositivoPrinter() async {
    setState(() {
      _isTesting = true;
      _statusMessage = 'Procurando e testando impressora POSITIVO...';
    });

    try {
      // Buscar impressoras disponíveis (Bluetooth + Serial)
      List<Printer> printers = await _printerService.discoverAllPrinters();
      
      // Procurar por impressora com nome "POSITIVO"
      Printer? positivoPrinter = printers.cast<Printer?>().firstWhere(
        (printer) => printer?.name.toUpperCase().contains('POSITIVO') == true,
        orElse: () => null,
      );

      if (positivoPrinter == null) {
        throw Exception('Impressora POSITIVO não encontrada. Certifique-se de que está pareada e ligada.');
      }

      setState(() {
        _statusMessage = 'Impressora POSITIVO encontrada. Conectando...';
      });

      // Conectar à impressora POSITIVO
      bool connected = await _printerService.connectToPrinter(positivoPrinter);
      
      if (!connected) {
        throw Exception('Falha ao conectar com a impressora POSITIVO');
      }

      setState(() {
        _statusMessage = 'Conectado à POSITIVO. Enviando teste...';
      });

      // Aguardar um pouco para estabilizar a conexão
      await Future.delayed(const Duration(seconds: 1));

      // Testar a impressão
      bool testSuccess = await _printerService.testPrint();
      
      if (testSuccess) {
        setState(() {
          _statusMessage = 'Teste enviado para impressora POSITIVO com sucesso!';
        });
        _showSuccessDialog('Teste POSITIVO Enviado', 
            'O teste foi enviado para a impressora POSITIVO. Verifique se o recibo foi impresso corretamente.');
      } else {
        throw Exception('Falha no teste de impressão POSITIVO');
      }
      
    } catch (e) {
      setState(() {
        _statusMessage = 'Erro no teste POSITIVO: $e';
      });
      _showErrorDialog('Erro no Teste POSITIVO', e.toString());
    } finally {
      setState(() {
        _isTesting = false;
      });
    }
  }

  Future<void> _testPositivoSerialForced() async {
    setState(() {
      _isTesting = true;
      _statusMessage = 'Verificando suporte a portas seriais...';
    });

    try {
      // Primeiro: Verificar se o suporte a serial está disponível
      _log('🔍 === INICIANDO VERIFICAÇÃO DE SUPORTE SERIAL ===');
      
      List<String> availablePorts;
      
      try {
        availablePorts = SerialPort.availablePorts;
        _log('✅ Biblioteca libserialport carregada com sucesso');
      } catch (libraryError) {
        _log('❌ ERRO: Biblioteca libserialport não disponível');
        _log('   Detalhes: $libraryError');
        
        if (libraryError.toString().contains('libserialport.so') || 
            libraryError.toString().contains('Failed to load dynamic library')) {
          _log('� DIAGNÓSTICO: Suporte a serial não está disponível nesta plataforma');
          _log('   - Em dispositivos móveis (iOS/Android), portas seriais USB não são suportadas nativamente');
          _log('   - Para comunicação serial, use:');
          _log('     • Bluetooth para impressoras com módulo BT');
          _log('     • WiFi para impressoras com conectividade sem fio');
          _log('     • Adaptadores USB-OTG específicos (limitado)');
          
          setState(() {
            _statusMessage = 'Suporte a serial não disponível nesta plataforma';
          });
          
          _showErrorDialog(
            'Suporte Serial Não Disponível', 
            'A funcionalidade de porta serial não está disponível nesta plataforma.\n\n'
            'Possíveis soluções:\n'
            '• Use conexão Bluetooth se a impressora suportar\n'
            '• Conecte via WiFi se disponível\n'
            '• Em computadores desktop, instale os drivers necessários\n\n'
            'Erro técnico:\n${libraryError.toString()}'
          );
          
          return;
        } else {
          // Erro diferente, re-throw
          rethrow;
        }
      }
      
      _log('�📋 Total de portas seriais encontradas: ${availablePorts.length}');
      
      if (availablePorts.isEmpty) {
        _log('⚠️ NENHUMA porta serial disponível encontrada!');
        _log('   Possíveis causas:');
        _log('   - Nenhum dispositivo serial conectado');
        _log('   - Drivers não instalados');
        _log('   - Dispositivos não reconhecidos pelo sistema');
      } else {
        _log('📍 Portas seriais disponíveis:');
        for (int i = 0; i < availablePorts.length; i++) {
          String portName = availablePorts[i];
          _log('   ${i + 1}. $portName');
          
          // Tentar obter informações detalhadas da porta
          try {
            SerialPort port = SerialPort(portName);
            String? description = port.description;
            String? manufacturer = port.manufacturer;
            
            _log('      - Descrição: ${description ?? "N/A"}');
            _log('      - Fabricante: ${manufacturer ?? "N/A"}');
            
            // Verificar se contém "POSITIVO" no nome ou descrição
            bool isPossiblePositivo = portName.toUpperCase().contains('POSITIVO') ||
                                    (description != null && description.toUpperCase().contains('POSITIVO'));
            if (isPossiblePositivo) {
              _log('      ⭐ POSSÍVEL PORTA POSITIVO DETECTADA!');
            }
          } catch (portError) {
            _log('      ⚠️ Erro ao obter detalhes: $portError');
          }
        }
      }
      
      // Verificar especificamente se porta "POSITIVO" existe
      bool positivoPortExists = availablePorts.contains('POSITIVO');
      _log('🎯 Porta "POSITIVO" existe? ${positivoPortExists ? "SIM" : "NÃO"}');
      
      _log('🔍 === VERIFICAÇÃO DE SUPORTE SERIAL CONCLUÍDA ===');

      setState(() {
        _statusMessage = 'Forçando conexão serial POSITIVO...';
      });

      // Criar impressora serial forçando porta POSITIVO
      final positivoPrinter = Printer(
        name: 'POSITIVO (Forçado)',
        address: 'POSITIVO',
        type: PrinterType.serial,
        serialPort: 'POSITIVO',
        baudRate: 9600,
      );

      setState(() {
        _statusMessage = 'Tentando conectar na porta serial POSITIVO...';
      });

      // Conectar à impressora serial forçada
      bool connected = await _printerService.connectToPrinter(positivoPrinter);
      
      if (!connected) {
        throw Exception('Falha ao conectar com a porta serial POSITIVO');
      }

      setState(() {
        _statusMessage = 'Conectado na porta POSITIVO. Enviando teste...';
      });

      // Aguardar um pouco para estabilizar a conexão
      await Future.delayed(const Duration(seconds: 1));

      // Testar a impressão
      bool testSuccess = await _printerService.testPrint();
      
      if (testSuccess) {
        setState(() {
          _statusMessage = 'Teste enviado para porta serial POSITIVO com sucesso!';
        });
        _showSuccessDialog('Teste Serial POSITIVO Enviado', 
            'O teste foi enviado para a porta serial POSITIVO.\n\nSe não imprimiu, verifique:\n• Se a impressora está conectada via USB\n• Se a impressora está ligada\n• Se o cabo USB está funcionando\n• Se o driver da porta serial está instalado');
      } else {
        throw Exception('Falha no teste de impressão serial POSITIVO');
      }

    } catch (e) {
      _log('❌ ERRO NO TESTE SERIAL POSITIVO FORÇADO:', level: 'ERROR', error: e.toString());
      setState(() {
        _statusMessage = 'Erro no teste serial POSITIVO: $e';
      });
      _showErrorDialog('Erro no Teste Serial POSITIVO', e.toString());
    } finally {
      setState(() {
        _isTesting = false;
      });
    }
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green),
            const SizedBox(width: 8),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentPrinterCard() {
    final selectedPrinter = _printerService.selectedPrinter;
    final isConnected = _printerService.isConnected;

    if (selectedPrinter == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(
                Icons.print_disabled,
                size: 48,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 8),
              Text(
                'Nenhuma impressora selecionada',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Escaneie e conecte-se a uma impressora',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isConnected ? Icons.print : Icons.print_outlined,
                  color: isConnected ? Colors.green : Colors.grey,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedPrinter.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        selectedPrinter.address,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isConnected ? Colors.green : Colors.grey,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isConnected ? 'CONECTADO' : 'DESCONECTADO',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (isConnected) ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isTesting ? null : _testThermalPrinter,
                      icon: _isTesting 
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.print),
                      label: Text(_isTesting ? 'Testando...' : 'Testar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _disconnectPrinter,
                      icon: const Icon(Icons.bluetooth_disabled),
                      label: const Text('Desconectar'),
                    ),
                  ),
                ] else ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isConnecting 
                          ? null 
                          : () => _connectToPrinter(selectedPrinter),
                      icon: _isConnecting 
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.bluetooth_connected),
                      label: Text(_isConnecting ? 'Conectando...' : 'Conectar'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrintersList() {
    if (_discoveredPrinters.isEmpty && !_isScanning) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(
                Icons.bluetooth_searching,
                size: 48,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 16),
              Text(
                'Nenhuma impressora encontrada',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Toque em "Procurar Impressoras" para descobrir dispositivos Bluetooth',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Impressoras Disponíveis',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        ..._discoveredPrinters.map((printer) => Card(
          child: ListTile(
            leading: Icon(
              Icons.print,
              color: printer.type == PrinterType.bluetooth 
                  ? Colors.blue 
                  : Colors.grey,
            ),
            title: Text(printer.name),
            subtitle: Text('${printer.type.displayName} • ${printer.address}'),
            trailing: _printerService.selectedPrinter?.address == printer.address
                ? const Icon(Icons.check_circle, color: Colors.green)
                : IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () => _connectToPrinter(printer),
                  ),
            onTap: () => _connectToPrinter(printer),
          ),
        )),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuração de Impressora'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: RefreshIndicator(
        onRefresh: _scanForPrinters,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Status atual da impressora
              Text(
                'Impressora Atual',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              _buildCurrentPrinterCard(),
              const SizedBox(height: 24),

              // Botão de busca
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isScanning ? null : _scanForPrinters,
                  icon: _isScanning 
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.bluetooth_searching),
                  label: Text(_isScanning 
                      ? 'Procurando Impressoras...' 
                      : 'Procurar Impressoras'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Botão específico para testar impressora POSITIVO
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isTesting ? null : _testPositivoPrinter,
                  icon: _isTesting 
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.print, color: Colors.orange),
                  label: Text(_isTesting 
                      ? 'Testando POSITIVO...' 
                      : 'Testar Impressora POSITIVO'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: Colors.orange),
                    foregroundColor: Colors.orange,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Botão específico para forçar teste serial POSITIVO
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isTesting ? null : _testPositivoSerialForced,
                  icon: _isTesting 
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.usb, color: Colors.red),
                  label: Text(_isTesting 
                      ? 'Testando Serial POSITIVO...' 
                      : 'Forçar Teste Serial POSITIVO'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: Colors.red),
                    foregroundColor: Colors.red,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Botão específico para teste da impressora térmica
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isTesting ? null : _testThermalPrinter,
                  icon: _isTesting 
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.local_print_shop, color: Colors.white),
                  label: Text(_isTesting 
                      ? 'Testando Térmica...' 
                      : 'Teste Impressora Térmica'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Botão de diagnóstico avançado
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isDiagnosing ? null : _diagnosticTest,
                  icon: _isDiagnosing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.bug_report, color: Colors.white),
                  label: Text(_isDiagnosing 
                      ? 'Diagnosticando...' 
                      : 'Diagnóstico Avançado'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Status message
              if (_statusMessage != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_statusMessage!)),
                    ],
                  ),
                ),
              
              if (_statusMessage != null) const SizedBox(height: 16),

              // Lista de impressoras
              _buildPrintersList(),
              
              const SizedBox(height: 32),

              // Informações adicionais
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.info, color: Colors.blue),
                          const SizedBox(width: 8),
                          Text(
                            'Informações e Solução de Problemas',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        '• Certifique-se de que o Bluetooth está habilitado\n'
                        '• A impressora deve estar pareada com o dispositivo\n'
                        '• Apenas impressoras térmicas são suportadas\n'
                        '• Use o Diagnóstico Avançado para identificar problemas\n'
                        '• O botão POSITIVO conecta automaticamente\n'
                        '• Se não imprimir: verifique papel, energia e compatibilidade ESC/POS\n'
                        '• Mantenha a impressora próxima (máx 10 metros)\n'
                        '• Puxe para baixo para atualizar a lista',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}