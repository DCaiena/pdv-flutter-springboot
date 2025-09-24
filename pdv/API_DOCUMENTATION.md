# API do Sistema PDV

O backend do sistema PDV está rodando na porta **8080** e oferece as seguintes APIs REST:

## 📋 Estrutura das APIs

### Base URL
```
http://localhost:8080/api
```

## 🛍️ **PRODUTOS**

### Listar todos os produtos
```http
GET /api/produtos
```

### Listar produtos ativos
```http
GET /api/produtos/ativos
```

### Buscar produto por ID
```http
GET /api/produtos/{id}
```

### Buscar produto por código
```http
GET /api/produtos/codigo/{codigo}
```

### Buscar produtos por categoria
```http
GET /api/produtos/categoria/{categoria}
```

### Buscar produtos (nome ou código)
```http
GET /api/produtos/buscar?q={termo}
```

### Criar produto
```http
POST /api/produtos
Content-Type: application/json

{
    "nome": "Produto Exemplo",
    "descricao": "Descrição do produto",
    "codigo": "PROD001",
    "preco": 29.90,
    "estoque": 100,
    "categoria": "Eletrônicos",
    "unidadeMedida": "UN"
}
```

### Atualizar produto
```http
PUT /api/produtos/{id}
Content-Type: application/json

{
    "nome": "Produto Atualizado",
    "descricao": "Nova descrição",
    "codigo": "PROD001",
    "preco": 35.90,
    "estoque": 80,
    "categoria": "Eletrônicos",
    "unidadeMedida": "UN"
}
```

### Deletar produto (soft delete)
```http
DELETE /api/produtos/{id}
```

### Atualizar estoque
```http
PATCH /api/produtos/{id}/estoque?quantidade={quantidade}
```

## 👥 **CLIENTES**

### Listar todos os clientes
```http
GET /api/clientes
```

### Listar clientes ativos
```http
GET /api/clientes/ativos
```

### Buscar cliente por ID
```http
GET /api/clientes/{id}
```

### Buscar cliente por CPF
```http
GET /api/clientes/cpf/{cpf}
```

### Buscar cliente por email
```http
GET /api/clientes/email/{email}
```

### Buscar clientes por nome
```http
GET /api/clientes/buscar/nome?nome={nome}
```

### Buscar clientes por telefone
```http
GET /api/clientes/buscar/telefone?telefone={telefone}
```

### Criar cliente
```http
POST /api/clientes
Content-Type: application/json

{
    "nome": "João Silva",
    "email": "joao@email.com",
    "telefone": "(11) 99999-9999",
    "cpf": "123.456.789-00",
    "endereco": "Rua das Flores, 123",
    "cidade": "São Paulo",
    "estado": "SP",
    "cep": "01234-567"
}
```

### Atualizar cliente
```http
PUT /api/clientes/{id}
Content-Type: application/json

{
    "nome": "João Silva Santos",
    "email": "joao.santos@email.com",
    "telefone": "(11) 88888-8888",
    "cpf": "123.456.789-00",
    "endereco": "Rua das Rosas, 456",
    "cidade": "São Paulo",
    "estado": "SP",
    "cep": "01234-567"
}
```

### Deletar cliente (soft delete)
```http
DELETE /api/clientes/{id}
```

## 💰 **VENDAS**

### Listar todas as vendas
```http
GET /api/vendas
```

### Buscar venda por ID
```http
GET /api/vendas/{id}
```

### Buscar vendas por cliente
```http
GET /api/vendas/cliente/{clienteId}
```

### Buscar vendas por status
```http
GET /api/vendas/status/{status}
```
Status possíveis: `PENDENTE`, `FINALIZADA`, `CANCELADA`

### Buscar vendas por vendedor
```http
GET /api/vendas/vendedor/{vendedorId}
```

### Buscar vendas por período
```http
GET /api/vendas/periodo?inicio=2024-01-01T00:00:00&fim=2024-12-31T23:59:59
```

### Buscar vendas recentes
```http
GET /api/vendas/recentes
```

### Criar venda
```http
POST /api/vendas
Content-Type: application/json

{
    "clienteId": "cliente_id_opcional",
    "itens": [
        {
            "produtoId": "produto_id_1",
            "quantidade": 2,
            "desconto": 0.00
        },
        {
            "produtoId": "produto_id_2",
            "quantidade": 1,
            "desconto": 5.00
        }
    ],
    "desconto": 10.00,
    "formaPagamento": "CARTAO_CREDITO",
    "observacoes": "Entrega expressa",
    "vendedorId": "vendedor_id",
    "nomeVendedor": "Maria Santos"
}
```

Formas de pagamento: `DINHEIRO`, `CARTAO_CREDITO`, `CARTAO_DEBITO`, `PIX`, `BOLETO`

### Finalizar venda
```http
PATCH /api/vendas/{id}/finalizar
```

### Cancelar venda
```http
PATCH /api/vendas/{id}/cancelar
```

### Relatório de total de vendas por período
```http
GET /api/vendas/relatorio/total?inicio=2024-01-01T00:00:00&fim=2024-12-31T23:59:59
```

## 🔧 **Recursos Adicionais**

### CORS
- Todas as APIs possuem CORS habilitado para `*`
- Métodos permitidos: `GET`, `POST`, `PUT`, `DELETE`, `OPTIONS`, `PATCH`

### Validações
- **Produtos**: Código único obrigatório
- **Clientes**: CPF único obrigatório, email único se fornecido
- **Vendas**: Validação de estoque, produtos existentes

### Soft Delete
- Produtos e clientes não são removidos fisicamente
- São marcados como `ativo: false`

### Controle de Estoque
- Estoque é atualizado automaticamente ao finalizar venda
- Validação de estoque disponível antes de finalizar venda

## 📱 **Para usar no Flutter**

No seu app Flutter, você pode fazer requisições HTTP para essas APIs:

```dart
// Exemplo de busca de produtos
final response = await http.get(
  Uri.parse('http://localhost:8080/api/produtos/ativos'),
  headers: {'Content-Type': 'application/json'},
);

// Exemplo de criação de venda
final response = await http.post(
  Uri.parse('http://localhost:8080/api/vendas'),
  headers: {'Content-Type': 'application/json'},
  body: json.encode({
    'itens': [
      {
        'produtoId': 'produto_id',
        'quantidade': 2
      }
    ],
    'formaPagamento': 'DINHEIRO'
  }),
);
```

## 🛠️ **MongoDB**

Para persistir os dados, você precisa ter o MongoDB rodando:

```bash
# Instalar MongoDB (macOS)
brew install mongodb-community

# Iniciar MongoDB
brew services start mongodb-community

# Ou via Docker
docker run -d -p 27017:27017 --name mongodb mongo
```

A aplicação tentará conectar automaticamente no `localhost:27017`.