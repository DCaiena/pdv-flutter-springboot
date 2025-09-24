package com.caiena.pdv.dto;

import lombok.Data;

@Data
public class ClienteDTO {
    private String nome;
    private String email;
    private String telefone;
    private String cpf;
    private String endereco;
    private String cidade;
    private String estado;
    private String cep;
}