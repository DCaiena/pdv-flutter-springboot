package com.caiena.pdv.repository;

import com.caiena.pdv.model.Venda;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.data.mongodb.repository.Query;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.List;

@Repository
public interface VendaRepository extends MongoRepository<Venda, String> {
    
    List<Venda> findByClienteId(String clienteId);
    
    List<Venda> findByStatus(String status);
    
    List<Venda> findByVendedorId(String vendedorId);
    
    @Query("{ 'dataVenda': { $gte: ?0, $lte: ?1 } }")
    List<Venda> findByDataVendaBetween(LocalDateTime startDate, LocalDateTime endDate);
    
    @Query("{ 'dataVenda': { $gte: ?0, $lte: ?1 }, 'status': ?2 }")
    List<Venda> findByDataVendaBetweenAndStatus(LocalDateTime startDate, LocalDateTime endDate, String status);
    
    @Query(value = "{ 'status': 'FINALIZADA' }", sort = "{ 'dataVenda': -1 }")
    List<Venda> findRecentSales();
}