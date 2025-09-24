package com.caiena.pdv.dto;

import lombok.Data;

import java.math.BigDecimal;

@Data
public class ProdutoDTO {
    private String nome;
    private String descricao;
    private String codigo;
    private BigDecimal preco;
    private Integer estoque;
    private String categoria;
    private String unidadeMedida;
}