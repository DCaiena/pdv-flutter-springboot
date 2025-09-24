# Sistema de Configuração de Impressoras

## Visão Geral

O sistema de configuração de impressoras permite conectar e gerenciar impressoras térmicas via Bluetooth para impressão de recibos e cupons fiscais no seu sistema PDV.

## Recursos Implementados

### 🔍 **Descoberta de Impressoras**
- Busca automática por impressoras Bluetooth pareadas
- Filtro inteligente que identifica dispositivos de impressão
- Suporte para marcas comuns: Zebra, Epson, Bixolon, Citizen

### 📱 **Conectividade Bluetooth**
- Conexão fácil via Bluetooth Serial
- Verificação automática do status do Bluetooth
- Solicitação automática de habilitação do Bluetooth
- Reconexão automática com impressora salva

### 🖨️ **Teste de Impressão**
- Função de teste com recibo de exemplo
- Verificação de conectividade
- Teste de caracteres especiais e acentos
- Validação de impressão de símbolos e números

### 💾 **Gerenciamento**
- Salvamento da impressora selecionada
- Lista de impressoras descobertas
- Status de conexão em tempo real
- Persistência das configurações

## Como Usar

### 1. **Acesso à Configuração**
1. Abra o aplicativo PDV
2. Vá para a aba "Perfil"
3. Toque em "Configurar Impressora"

### 2. **Primeira Configuração**
1. Certifique-se de que o Bluetooth está ativado
2. Pareie sua impressora térmica nas configurações do dispositivo
3. No app, toque em "Procurar Impressoras"
4. Selecione sua impressora na lista
5. Aguarde a conexão ser estabelecida

### 3. **Teste da Impressora**
1. Com a impressora conectada, toque em "Testar"
2. Verifique se o recibo de teste foi impresso
3. Se não imprimir, verifique:
   - Se a impressora está ligada
   - Se há papel na impressora
   - Se a conexão Bluetooth está estável

### 4. **Usando a Impressora no Sistema**
```dart
// Exemplo de uso nos seus componentes
final printerService = PrinterService();

// Verificar se está conectada
if (printerService.isConnected) {
  // Imprimir um recibo personalizado
  await printerService.printReceipt(receiptContent);
}
```

## Estrutura dos Arquivos

```
lib/
├── models/
│   └── printer.dart                 # Modelo de dados da impressora
├── services/
│   └── printer_service.dart         # Serviço de gerenciamento
├── screens/
│   └── printer_config_screen.dart   # Tela de configuração
└── screens/
    └── profile_page.dart            # Acesso via perfil (atualizado)
```

## Classes Principais

### **PrinterService**
Serviço singleton que gerencia toda a funcionalidade da impressora:

```dart
// Inicializar o serviço
await PrinterService().initialize();

// Descobrir impressoras
List<Printer> printers = await PrinterService().discoverBluetoothPrinters();

// Conectar
bool success = await PrinterService().connectToPrinter(printer);

// Testar
bool tested = await PrinterService().testPrinter();

// Imprimir
bool printed = await PrinterService().printReceipt(content);
```

### **Printer Model**
Modelo de dados que representa uma impressora:

```dart
Printer printer = Printer(
  name: 'Impressora Térmica',
  address: '00:11:22:33:44:55',
  type: PrinterType.bluetooth,
  isConnected: true,
  alias: 'Caixa Principal',
);
```

## Tipos de Impressora Suportados

| Tipo | Status | Descrição |
|------|--------|-----------|
| 🔵 Bluetooth | ✅ Implementado | Impressoras térmicas via Bluetooth Serial |
| 📡 Wi-Fi | 🚧 Planejado | Impressoras de rede (futuro) |
| 🔌 USB | 🚧 Planejado | Impressoras USB diretas (futuro) |

## Comandos de Impressão

O sistema usa comandos ESC/POS padrão para impressoras térmicas:

```dart
String receiptContent = '''
================================
        NOME DA EMPRESA
================================

Data: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}
Hora: ${DateTime.now().hour}:${DateTime.now().minute}

Item                    Valor
Produto Teste           R\$ 10,00
Produto 2               R\$ 25,50
                       --------
Total:                  R\$ 35,50

================================
     Obrigado pela compra!
================================




''';
```

## Troubleshooting

### **Problemas Comuns**

#### ❌ "Bluetooth não está habilitado"
- **Solução**: Ativar Bluetooth nas configurações do dispositivo
- O app tentará ativar automaticamente

#### ❌ "Nenhuma impressora encontrada"
- **Verificar**: Se a impressora está pareada
- **Solução**: Parear a impressora nas configurações do Bluetooth primeiro

#### ❌ "Erro ao conectar à impressora"
- **Verificar**: Se a impressora está ligada e próxima
- **Verificar**: Se outra aplicação não está usando a impressora
- **Solução**: Tentar desparear e parear novamente

#### ❌ "Teste de impressão não funciona"
- **Verificar**: Se há papel na impressora
- **Verificar**: Se a impressora suporta comandos ESC/POS
- **Verificar**: Se a impressora está no modo certo (não em modo de configuração)

### **Logs de Debug**

Para debug, o serviço usa `debugPrint`. Para ver os logs em produção, adicione:

```dart
import 'package:flutter/foundation.dart';

// No início do app
if (kDebugMode) {
  debugPrint('Debug mode ativado para impressora');
}
```

## Permissões Necessárias

### **Android (android/app/src/main/AndroidManifest.xml)**
```xml
<uses-permission android:name="android.permission.BLUETOOTH" />
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

### **iOS (ios/Runner/Info.plist)**
```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Este app precisa de acesso ao Bluetooth para conectar às impressoras</string>
```

## Integração com o Sistema PDV

Para integrar a impressão com suas vendas:

```dart
// No carrinho de compras ou finalização de venda
final printerService = PrinterService();

if (printerService.isConnected) {
  String receipt = generateSaleReceipt(sale);
  bool success = await printerService.printReceipt(receipt);
  
  if (success) {
    showSuccessMessage('Recibo impresso com sucesso!');
  } else {
    showErrorMessage('Erro ao imprimir. Verifique a impressora.');
  }
} else {
  showErrorMessage('Nenhuma impressora conectada');
}
```

## Próximos Passos

1. **Implementar geração automática de recibos** a partir dos dados de venda
2. **Adicionar suporte a impressoras Wi-Fi** para maior flexibilidade
3. **Criar templates de recibo personalizáveis**
4. **Adicionar configurações avançadas** (tamanho papel, velocidade, etc.)
5. **Implementar impressão de código de barras e QR codes**

---

## Dependências

- `flutter_bluetooth_serial: ^0.4.0` - Conectividade Bluetooth
- `shared_preferences: ^2.2.2` - Armazenamento local

Para instalar as dependências:
```bash
flutter pub get
```