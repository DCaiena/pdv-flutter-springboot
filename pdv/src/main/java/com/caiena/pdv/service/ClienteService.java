package com.caiena.pdv.service;

import com.caiena.pdv.dto.ClienteDTO;
import com.caiena.pdv.model.Cliente;
import com.caiena.pdv.repository.ClienteRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Service
@RequiredArgsConstructor
public class ClienteService {
    
    private final ClienteRepository clienteRepository;
    
    public List<Cliente> listarTodos() {
        return clienteRepository.findAll();
    }
    
    public List<Cliente> listarAtivos() {
        return clienteRepository.findByAtivoTrue();
    }
    
    public Optional<Cliente> buscarPorId(String id) {
        return clienteRepository.findById(id);
    }
    
    public Optional<Cliente> buscarPorCpf(String cpf) {
        return clienteRepository.findByCpf(cpf);
    }
    
    public Optional<Cliente> buscarPorEmail(String email) {
        return clienteRepository.findByEmail(email);
    }
    
    public List<Cliente> buscarPorNome(String nome) {
        return clienteRepository.findByNomeContainingIgnoreCase(nome);
    }
    
    public List<Cliente> buscarPorTelefone(String telefone) {
        return clienteRepository.findByTelefoneContaining(telefone);
    }
    
    public Cliente criar(ClienteDTO clienteDTO) {
        // Verificar se já existe cliente com o mesmo CPF
        if (clienteRepository.findByCpf(clienteDTO.getCpf()).isPresent()) {
            throw new RuntimeException("Já existe um cliente com este CPF");
        }
        
        // Verificar se já existe cliente com o mesmo email
        if (clienteDTO.getEmail() != null && !clienteDTO.getEmail().isEmpty() 
            && clienteRepository.findByEmail(clienteDTO.getEmail()).isPresent()) {
            throw new RuntimeException("Já existe um cliente com este email");
        }
        
        Cliente cliente = new Cliente();
        cliente.setNome(clienteDTO.getNome());
        cliente.setEmail(clienteDTO.getEmail());
        cliente.setTelefone(clienteDTO.getTelefone());
        cliente.setCpf(clienteDTO.getCpf());
        cliente.setEndereco(clienteDTO.getEndereco());
        cliente.setCidade(clienteDTO.getCidade());
        cliente.setEstado(clienteDTO.getEstado());
        cliente.setCep(clienteDTO.getCep());
        cliente.setAtivo(true);
        cliente.setDataCriacao(LocalDateTime.now());
        cliente.setDataAtualizacao(LocalDateTime.now());
        
        return clienteRepository.save(cliente);
    }
    
    public Cliente atualizar(String id, ClienteDTO clienteDTO) {
        Cliente cliente = clienteRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Cliente não encontrado"));
        
        // Verificar se o CPF não está sendo usado por outro cliente
        Optional<Cliente> clienteComCpf = clienteRepository.findByCpf(clienteDTO.getCpf());
        if (clienteComCpf.isPresent() && !clienteComCpf.get().getId().equals(id)) {
            throw new RuntimeException("Já existe um cliente com este CPF");
        }
        
        // Verificar se o email não está sendo usado por outro cliente
        if (clienteDTO.getEmail() != null && !clienteDTO.getEmail().isEmpty()) {
            Optional<Cliente> clienteComEmail = clienteRepository.findByEmail(clienteDTO.getEmail());
            if (clienteComEmail.isPresent() && !clienteComEmail.get().getId().equals(id)) {
                throw new RuntimeException("Já existe um cliente com este email");
            }
        }
        
        cliente.setNome(clienteDTO.getNome());
        cliente.setEmail(clienteDTO.getEmail());
        cliente.setTelefone(clienteDTO.getTelefone());
        cliente.setCpf(clienteDTO.getCpf());
        cliente.setEndereco(clienteDTO.getEndereco());
        cliente.setCidade(clienteDTO.getCidade());
        cliente.setEstado(clienteDTO.getEstado());
        cliente.setCep(clienteDTO.getCep());
        cliente.setDataAtualizacao(LocalDateTime.now());
        
        return clienteRepository.save(cliente);
    }
    
    public void deletar(String id) {
        Cliente cliente = clienteRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Cliente não encontrado"));
        
        cliente.setAtivo(false);
        cliente.setDataAtualizacao(LocalDateTime.now());
        clienteRepository.save(cliente);
    }
}