`timescale 1ns/1ps

module testbench_submodulo_3;
  
  // Sinais
  logic clk;
  logic rst;
  logic enable;
  logic infravermelho;
  logic C;
  
  // Parâmetro local para testes - DEVE SER O MESMO EM TODOS OS LUGARES
  localparam TEST_AUTO_SHUTDOWN_T = 1500;  // Use 1500 para testes rápidos
  
  // Instanciando o modulo DUT (Design Under Test)
  submodulo_3 #(
    .AUTO_SHUTDOWN_T(TEST_AUTO_SHUTDOWN_T)  // Usando o mesmo parâmetro
  ) DUT (
    .clk(clk),
    .rst(rst),
    .enable(enable),
    .infravermelho(infravermelho),
    .C(C)
  );
  
  // Definição de Tasks
  task run_reset(int pulsos);
    begin
      $display("\n>>> EXECUTANDO TESTE: DE RESET POR %0d PULSOS <<<", pulsos);
      
      // Setando estado de repouso (inicial) 
      enable = 0;
      infravermelho = 1;
      
      // Aplicando e mantendo o reset por pulsos de clock
      rst = 1;
      repeat(pulsos) @(posedge clk);
      
      // Soltando o reset e esperando estabilizar 
      rst = 0;
      repeat(4) @(posedge clk);

      // Verificando o estado
      if (DUT.estado.name() != "INICIAL")
        $error("ERRO: Não está no estado INICIAL após o RESET. Estado atual: %s", DUT.estado.name());
      else
        $display("SUCESSO: Reset funcionou corretamente");
    end
  endtask

  task initial_to_count();
    begin
      $display("\n>>> EXECUTANDO TESTE: INICIAL -> CONTANDO <<<");
      
      // Setando condições para transição
      infravermelho = 0;
      enable = 1;
      
      // Espera estabilização
      repeat(2) @(posedge clk);
      
      if (DUT.estado.name() == "CONTANDO")
        $display("SUCESSO: Transição INICIAL -> CONTANDO ocorreu");
      else
        $error("FALHA: Não transicionou para CONTANDO. Estado atual: %s", DUT.estado.name());
    end
  endtask
  
  task infra_or_not_enable();
    begin 
      $display("\n>>> EXECUTANDO TESTE: CONTANDO -> INICIAL (interrupção) <<<");
      
      // Setando infra pra 1 OU enable pra 0
      enable = 0;
      infravermelho = 1;
      
      // Espera estabilização
      repeat(2) @(posedge clk);
      
      if (DUT.estado.name() == "INICIAL")
        $display("SUCESSO: Interrupção funcionou - retornou para INICIAL");
      else
        $error("FALHA: Não retornou para INICIAL. Estado atual: %s", DUT.estado.name());
    end
  endtask

  task verify_timeout;
    begin
      integer i;
      $display("\n>>> EXECUTANDO TESTE: CONTANDO -> TEMP (timeout) <<<");
      $display("Aguardando %0d ciclos para timeout...", TEST_AUTO_SHUTDOWN_T);

      // Aguarda o timeout completo - USANDO O PARÂMETRO CORRETO
      for (i = 0; i < TEST_AUTO_SHUTDOWN_T; i = i + 1) begin
        @(posedge clk);
      end

      // Espera o pulso de transição
      @(posedge clk); 

      if (DUT.estado.name() == "TEMP") begin
        $display("SUCESSO: Transição para TEMP ocorreu no tempo esperado");
        // Verifica se C = 1 no estado TEMP
        if (C != 1)
          $error("ERRO: Saída C deve ser 1 no estado TEMP");
        else
          $display("SUCESSO: Saída C = 1 no estado TEMP");
      end else begin
        $error("FALHA: Timeout não levou ao estado TEMP. Estado atual: %s", DUT.estado.name());
      end

      // Espera o retorno automático de TEMP -> INICIAL
      @(posedge clk);
      
      if (DUT.estado.name() == "INICIAL") begin
        $display("SUCESSO: Retorno automático TEMP -> INICIAL ocorreu");
        // Verifica se C voltou para 0
        if (C != 0)
          $error("ERRO: Saída C deve ser 0 no estado INICIAL");
        else
          $display("SUCESSO: Saída C = 0 no estado INICIAL");
      end else begin
        $error("FALHA: Não retornou para INICIAL. Estado atual: %s", DUT.estado.name());
      end
    end
  endtask
  
  // Geração do clock
  initial begin 
    clk = 0;
    forever #(10ns/2) clk = ~clk;
  end
   
  // Sequência de teste principal
  initial begin
    // Configurações iniciais de monitoramento
    $timeformat(-9, 1, " ns", 12);
    
    $display("\n--- INÍCIO DA SEQUÊNCIA DE TESTES ---\n");
    $display("Parâmetro AUTO_SHUTDOWN_T = %0d ciclos", TEST_AUTO_SHUTDOWN_T);
    
    // Monitoramento
    $monitor("Tempo: %t | Estado: %s | Tc: %0d | IR: %b | En: %b | SAÍDA C: %b",
             $time, DUT.estado.name(), DUT.Tc, infravermelho, enable, C);
    
    // --- 1. TESTE DE RESET ---
    run_reset(5);
    
    // --- 2. TESTE DE INTERRUPÇÃO IMEDIATA ---
    
    // A. Transiciona para CONTANDO
    initial_to_count(); 
    
    // B. Espera alguns ciclos para garantir que o contador está ativo
    $display("Avançando contador por 100 ciclos...");
    repeat(100) @(posedge clk); 
    
    // C. Força o retorno imediato
    infra_or_not_enable();
    
    // --- 3. TESTE DE TIMEOUT COMPLETO ---
    run_reset(2);
    initial_to_count();
    verify_timeout();
    
    // 4. Finalização
    #100ns;
    $display("\n--- TODOS OS TESTES CONCLUÍDOS ---");
    $display("--- FIM DA SIMULAÇÃO ---");
    $finish;
  end
  
endmodule