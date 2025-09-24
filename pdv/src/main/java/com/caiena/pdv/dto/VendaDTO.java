package com.caiena.pdv.dto;

import com.caiena.pdv.model.ItemVenda;
import lombok.Data;

import java.math.BigDecimal;
import java.util.List;

@Data
public class VendaDTO {
    private String clienteId;
    private List<ItemVenda> itens;
    private BigDecimal desconto;
    private String formaPagamento;
    private String observacoes;
    private String vendedorId;
    private String nomeVendedor;
}