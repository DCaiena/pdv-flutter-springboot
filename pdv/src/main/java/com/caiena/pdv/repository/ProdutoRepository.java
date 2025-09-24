package com.caiena.pdv.repository;

import com.caiena.pdv.model.Produto;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.data.mongodb.repository.Query;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface ProdutoRepository extends MongoRepository<Produto, String> {
    
    Optional<Produto> findByCodigo(String codigo);
    
    List<Produto> findByAtivoTrue();
    
    List<Produto> findByCategoria(String categoria);
    
    @Query("{ 'nome': { $regex: ?0, $options: 'i' } }")
    List<Produto> findByNomeContainingIgnoreCase(String nome);
    
    @Query("{ 'codigo': { $regex: ?0, $options: 'i' } }")
    List<Produto> findByCodigoContainingIgnoreCase(String codigo);
    
    @Query("{ $or: [ { 'nome': { $regex: ?0, $options: 'i' } }, { 'codigo': { $regex: ?0, $options: 'i' } } ] }")
    List<Produto> findByNomeOrCodigoContainingIgnoreCase(String searchTerm);
}