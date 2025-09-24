package com.caiena.pdv.controller;

import com.caiena.pdv.dto.VendaDTO;
import com.caiena.pdv.model.Venda;
import com.caiena.pdv.service.VendaService;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@RestController
@RequestMapping("/api/vendas")
@RequiredArgsConstructor
@CrossOrigin(origins = "*")
public class VendaController {
    
    private final VendaService vendaService;
    
    @GetMapping
    public ResponseEntity<List<Venda>> listarTodas() {
        List<Venda> vendas = vendaService.listarTodas();
        return ResponseEntity.ok(vendas);
    }
    
    @GetMapping("/{id}")
    public ResponseEntity<Venda> buscarPorId(@PathVariable String id) {
        Optional<Venda> venda = vendaService.buscarPorId(id);
        return venda.map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }
    
    @GetMapping("/cliente/{clienteId}")
    public ResponseEntity<List<Venda>> buscarPorCliente(@PathVariable String clienteId) {
        List<Venda> vendas = vendaService.buscarPorCliente(clienteId);
        return ResponseEntity.ok(vendas);
    }
    
    @GetMapping("/status/{status}")
    public ResponseEntity<List<Venda>> buscarPorStatus(@PathVariable String status) {
        List<Venda> vendas = vendaService.buscarPorStatus(status);
        return ResponseEntity.ok(vendas);
    }
    
    @GetMapping("/vendedor/{vendedorId}")
    public ResponseEntity<List<Venda>> buscarPorVendedor(@PathVariable String vendedorId) {
        List<Venda> vendas = vendaService.buscarPorVendedor(vendedorId);
        return ResponseEntity.ok(vendas);
    }
    
    @GetMapping("/periodo")
    public ResponseEntity<List<Venda>> buscarPorPeriodo(
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime inicio,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime fim) {
        List<Venda> vendas = vendaService.buscarPorPeriodo(inicio, fim);
        return ResponseEntity.ok(vendas);
    }
    
    @GetMapping("/recentes")
    public ResponseEntity<List<Venda>> buscarVendasRecentes() {
        List<Venda> vendas = vendaService.buscarVendasRecentes();
        return ResponseEntity.ok(vendas);
    }
    
    @PostMapping
    public ResponseEntity<?> criarVenda(@RequestBody VendaDTO vendaDTO) {
        try {
            Venda venda = vendaService.criarVenda(vendaDTO);
            return ResponseEntity.status(HttpStatus.CREATED).body(venda);
        } catch (RuntimeException e) {
            return ResponseEntity.badRequest().body(e.getMessage());
        }
    }
    
    @PatchMapping("/{id}/finalizar")
    public ResponseEntity<?> finalizarVenda(@PathVariable String id) {
        try {
            Venda venda = vendaService.finalizarVenda(id);
            return ResponseEntity.ok(venda);
        } catch (RuntimeException e) {
            return ResponseEntity.badRequest().body(e.getMessage());
        }
    }
    
    @PatchMapping("/{id}/cancelar")
    public ResponseEntity<?> cancelarVenda(@PathVariable String id) {
        try {
            Venda venda = vendaService.cancelarVenda(id);
            return ResponseEntity.ok(venda);
        } catch (RuntimeException e) {
            return ResponseEntity.badRequest().body(e.getMessage());
        }
    }
    
    @GetMapping("/relatorio/total")
    public ResponseEntity<BigDecimal> calcularTotalVendasPeriodo(
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime inicio,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime fim) {
        BigDecimal total = vendaService.calcularTotalVendasPeriodo(inicio, fim);
        return ResponseEntity.ok(total);
    }
}