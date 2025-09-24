package com.caiena.pdv.model;

import lombok.Data;
import lombok.NoArgsConstructor;
import lombok.AllArgsConstructor;

import java.math.BigDecimal;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class ItemVenda {
    
    private String produtoId;
    private String nomeProduto;
    private String codigoProduto;
    private Integer quantidade;
    private BigDecimal precoUnitario;
    private BigDecimal desconto;
    private BigDecimal subtotal;
    
    public ItemVenda(String produtoId, String nomeProduto, String codigoProduto, Integer quantidade, BigDecimal precoUnitario) {
        this.produtoId = produtoId;
        this.nomeProduto = nomeProduto;
        this.codigoProduto = codigoProduto;
        this.quantidade = quantidade;
        this.precoUnitario = precoUnitario;
        this.desconto = BigDecimal.ZERO;
        this.subtotal = precoUnitario.multiply(BigDecimal.valueOf(quantidade));
    }
    
    public void calcularSubtotal() {
        BigDecimal valorComDesconto = precoUnitario.subtract(desconto);
        this.subtotal = valorComDesconto.multiply(BigDecimal.valueOf(quantidade));
    }
}