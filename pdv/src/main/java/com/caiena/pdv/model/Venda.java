package com.caiena.pdv.model;

import lombok.Data;
import lombok.NoArgsConstructor;
import lombok.AllArgsConstructor;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Document(collection = "vendas")
public class Venda {
    
    @Id
    private String id;
    
    private String clienteId;
    private String nomeCliente;
    private List<ItemVenda> itens;
    private BigDecimal subtotal;
    private BigDecimal desconto;
    private BigDecimal total;
    private String formaPagamento;
    private String status; // PENDENTE, FINALIZADA, CANCELADA
    private String observacoes;
    private LocalDateTime dataVenda;
    private String vendedorId;
    private String nomeVendedor;
    
    public enum StatusVenda {
        PENDENTE, FINALIZADA, CANCELADA
    }
    
    public enum FormaPagamento {
        DINHEIRO, CARTAO_CREDITO, CARTAO_DEBITO, PIX, BOLETO
    }
}