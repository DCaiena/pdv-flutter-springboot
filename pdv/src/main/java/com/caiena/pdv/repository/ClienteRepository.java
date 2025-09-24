package com.caiena.pdv.repository;

import com.caiena.pdv.model.Cliente;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.data.mongodb.repository.Query;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface ClienteRepository extends MongoRepository<Cliente, String> {
    
    Optional<Cliente> findByCpf(String cpf);
    
    Optional<Cliente> findByEmail(String email);
    
    List<Cliente> findByAtivoTrue();
    
    @Query("{ 'nome': { $regex: ?0, $options: 'i' } }")
    List<Cliente> findByNomeContainingIgnoreCase(String nome);
    
    @Query("{ 'telefone': { $regex: ?0, $options: 'i' } }")
    List<Cliente> findByTelefoneContaining(String telefone);
}