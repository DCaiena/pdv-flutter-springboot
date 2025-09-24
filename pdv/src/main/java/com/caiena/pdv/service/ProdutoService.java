package com.caiena.pdv.service;

import com.caiena.pdv.dto.ProdutoDTO;
import com.caiena.pdv.model.Produto;
import com.caiena.pdv.repository.ProdutoRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Service
@RequiredArgsConstructor
public class ProdutoService {
    
    private final ProdutoRepository produtoRepository;
    
    public List<Produto> listarTodos() {
        return produtoRepository.findAll();
    }
    
    public List<Produto> listarAtivos() {
        return produtoRepository.findByAtivoTrue();
    }
    
    public Optional<Produto> buscarPorId(String id) {
        return produtoRepository.findById(id);
    }
    
    public Optional<Produto> buscarPorCodigo(String codigo) {
        return produtoRepository.findByCodigo(codigo);
    }
    
    public List<Produto> buscarPorCategoria(String categoria) {
        return produtoRepository.findByCategoria(categoria);
    }
    
    public List<Produto> buscarPorNome(String nome) {
        return produtoRepository.findByNomeContainingIgnoreCase(nome);
    }
    
    public List<Produto> buscar(String searchTerm) {
        return produtoRepository.findByNomeOrCodigoContainingIgnoreCase(searchTerm);
    }
    
    public Produto criar(ProdutoDTO produtoDTO) {
        // Verificar se já existe produto com o mesmo código
        if (produtoRepository.findByCodigo(produtoDTO.getCodigo()).isPresent()) {
            throw new RuntimeException("Já existe um produto com este código");
        }
        
        Produto produto = new Produto();
        produto.setNome(produtoDTO.getNome());
        produto.setDescricao(produtoDTO.getDescricao());
        produto.setCodigo(produtoDTO.getCodigo());
        produto.setPreco(produtoDTO.getPreco());
        produto.setEstoque(produtoDTO.getEstoque());
        produto.setCategoria(produtoDTO.getCategoria());
        produto.setUnidadeMedida(produtoDTO.getUnidadeMedida() != null ? produtoDTO.getUnidadeMedida() : "UN");
        produto.setAtivo(true);
        produto.setDataCriacao(LocalDateTime.now());
        produto.setDataAtualizacao(LocalDateTime.now());
        
        return produtoRepository.save(produto);
    }
    
    public Produto atualizar(String id, ProdutoDTO produtoDTO) {
        Produto produto = produtoRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Produto não encontrado"));
        
        // Verificar se o código não está sendo usado por outro produto
        Optional<Produto> produtoComCodigo = produtoRepository.findByCodigo(produtoDTO.getCodigo());
        if (produtoComCodigo.isPresent() && !produtoComCodigo.get().getId().equals(id)) {
            throw new RuntimeException("Já existe um produto com este código");
        }
        
        produto.setNome(produtoDTO.getNome());
        produto.setDescricao(produtoDTO.getDescricao());
        produto.setCodigo(produtoDTO.getCodigo());
        produto.setPreco(produtoDTO.getPreco());
        produto.setEstoque(produtoDTO.getEstoque());
        produto.setCategoria(produtoDTO.getCategoria());
        produto.setUnidadeMedida(produtoDTO.getUnidadeMedida());
        produto.setDataAtualizacao(LocalDateTime.now());
        
        return produtoRepository.save(produto);
    }
    
    public void deletar(String id) {
        Produto produto = produtoRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Produto não encontrado"));
        
        produto.setAtivo(false);
        produto.setDataAtualizacao(LocalDateTime.now());
        produtoRepository.save(produto);
    }
    
    public void atualizarEstoque(String produtoId, Integer quantidade) {
        Produto produto = produtoRepository.findById(produtoId)
                .orElseThrow(() -> new RuntimeException("Produto não encontrado"));
        
        if (produto.getEstoque() < quantidade) {
            throw new RuntimeException("Estoque insuficiente");
        }
        
        produto.setEstoque(produto.getEstoque() - quantidade);
        produto.setDataAtualizacao(LocalDateTime.now());
        produtoRepository.save(produto);
    }
}