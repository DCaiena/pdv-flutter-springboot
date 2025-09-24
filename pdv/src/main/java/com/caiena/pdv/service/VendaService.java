package com.caiena.pdv.service;

import com.caiena.pdv.dto.VendaDTO;
import com.caiena.pdv.model.Cliente;
import com.caiena.pdv.model.ItemVenda;
import com.caiena.pdv.model.Produto;
import com.caiena.pdv.model.Venda;
import com.caiena.pdv.repository.VendaRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Service
@RequiredArgsConstructor
public class VendaService {
    
    private final VendaRepository vendaRepository;
    private final ProdutoService produtoService;
    private final ClienteService clienteService;
    
    public List<Venda> listarTodas() {
        return vendaRepository.findAll();
    }
    
    public Optional<Venda> buscarPorId(String id) {
        return vendaRepository.findById(id);
    }
    
    public List<Venda> buscarPorCliente(String clienteId) {
        return vendaRepository.findByClienteId(clienteId);
    }
    
    public List<Venda> buscarPorStatus(String status) {
        return vendaRepository.findByStatus(status);
    }
    
    public List<Venda> buscarPorVendedor(String vendedorId) {
        return vendaRepository.findByVendedorId(vendedorId);
    }
    
    public List<Venda> buscarPorPeriodo(LocalDateTime inicio, LocalDateTime fim) {
        return vendaRepository.findByDataVendaBetween(inicio, fim);
    }
    
    public List<Venda> buscarVendasRecentes() {
        return vendaRepository.findRecentSales();
    }
    
    public Venda criarVenda(VendaDTO vendaDTO) {
        // Validar cliente se fornecido
        String nomeCliente = "Cliente Avulso";
        if (vendaDTO.getClienteId() != null && !vendaDTO.getClienteId().isEmpty()) {
            Optional<Cliente> cliente = clienteService.buscarPorId(vendaDTO.getClienteId());
            if (cliente.isPresent()) {
                nomeCliente = cliente.get().getNome();
            } else {
                throw new RuntimeException("Cliente não encontrado");
            }
        }
        
        // Validar e processar itens da venda
        BigDecimal subtotal = BigDecimal.ZERO;
        for (ItemVenda item : vendaDTO.getItens()) {
            // Verificar se o produto existe
            Optional<Produto> produto = produtoService.buscarPorId(item.getProdutoId());
            if (produto.isEmpty()) {
                throw new RuntimeException("Produto não encontrado: " + item.getProdutoId());
            }
            
            // Verificar estoque
            if (produto.get().getEstoque() < item.getQuantidade()) {
                throw new RuntimeException("Estoque insuficiente para o produto: " + produto.get().getNome());
            }
            
            // Completar dados do item
            item.setNomeProduto(produto.get().getNome());
            item.setCodigoProduto(produto.get().getCodigo());
            item.setPrecoUnitario(produto.get().getPreco());
            
            // Calcular subtotal do item
            item.calcularSubtotal();
            subtotal = subtotal.add(item.getSubtotal());
        }
        
        // Criar a venda
        Venda venda = new Venda();
        venda.setClienteId(vendaDTO.getClienteId());
        venda.setNomeCliente(nomeCliente);
        venda.setItens(vendaDTO.getItens());
        venda.setSubtotal(subtotal);
        venda.setDesconto(vendaDTO.getDesconto() != null ? vendaDTO.getDesconto() : BigDecimal.ZERO);
        venda.setTotal(subtotal.subtract(venda.getDesconto()));
        venda.setFormaPagamento(vendaDTO.getFormaPagamento());
        venda.setStatus(Venda.StatusVenda.PENDENTE.toString());
        venda.setObservacoes(vendaDTO.getObservacoes());
        venda.setDataVenda(LocalDateTime.now());
        venda.setVendedorId(vendaDTO.getVendedorId());
        venda.setNomeVendedor(vendaDTO.getNomeVendedor());
        
        return vendaRepository.save(venda);
    }
    
    public Venda finalizarVenda(String vendaId) {
        Venda venda = vendaRepository.findById(vendaId)
                .orElseThrow(() -> new RuntimeException("Venda não encontrada"));
        
        if (!venda.getStatus().equals(Venda.StatusVenda.PENDENTE.toString())) {
            throw new RuntimeException("Somente vendas pendentes podem ser finalizadas");
        }
        
        // Atualizar estoque dos produtos
        for (ItemVenda item : venda.getItens()) {
            produtoService.atualizarEstoque(item.getProdutoId(), item.getQuantidade());
        }
        
        // Finalizar a venda
        venda.setStatus(Venda.StatusVenda.FINALIZADA.toString());
        return vendaRepository.save(venda);
    }
    
    public Venda cancelarVenda(String vendaId) {
        Venda venda = vendaRepository.findById(vendaId)
                .orElseThrow(() -> new RuntimeException("Venda não encontrada"));
        
        if (venda.getStatus().equals(Venda.StatusVenda.FINALIZADA.toString())) {
            throw new RuntimeException("Não é possível cancelar uma venda finalizada");
        }
        
        venda.setStatus(Venda.StatusVenda.CANCELADA.toString());
        return vendaRepository.save(venda);
    }
    
    public BigDecimal calcularTotalVendasPeriodo(LocalDateTime inicio, LocalDateTime fim) {
        List<Venda> vendas = vendaRepository.findByDataVendaBetweenAndStatus(
                inicio, fim, Venda.StatusVenda.FINALIZADA.toString());
        
        return vendas.stream()
                .map(Venda::getTotal)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
    }
}