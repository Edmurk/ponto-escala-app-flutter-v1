# Validação da versão acadêmica

Histórico de verificações de 08/12/2026, atualizado em 10/12/2026.

## Arquitetura

- Aplicativo Flutter com acesso direto ao MySQL/MariaDB.
- API HTTP e JWT removidos do código ativo.
- Senhas da aplicação protegidas com hash bcrypt no campo usuarios.senha desde 10/12/2026.
- Sessão local sem criptografia, com validade de 12 horas.
- Classes, arquivos e termos de negócio em português; nomes obrigatórios das bibliotecas preservados.

## Dados preservados na migração

- 3 usuários, 28 pontos e 18 escalas.
- Identificadores, relações entre registros, datas e horários preservados.
- As três contas locais mantêm a senha 1234.
- A conta de gerente continua com perfil de funcionário.
- Cópia anterior disponível em backups/antes-simplificacao-academica.

## Verificações executadas

- 14 testes aprovados: regras de ponto, conversão UTC, sessão salva, saída, expiração, usuário desativado, login, perfis, isolamento de registros, cadastro e edição de usuários, jornada, escalas, turnos noturnos e transação do lote.
- Integração executada somente no banco separado ponto_escala_teste.
- Os três acessos reais foram conferidos pelo MySQL direto e carregaram pontos e escalas.
- Compilação Windows de depuração concluída; executável em build/windows/x64/runner/Debug/ponto_escala.exe.
- Compilação Android de depuração concluída; pacote em build/app/outputs/flutter-apk/app-debug.apk.
- Preparação local do MySQL executada com sucesso após a migração.
- Análise sem erros ou avisos de compilação; permanecem informações de depreciação do Material emitidas pelo SDK Flutter instalado.

## Limites da validação

- O aplicativo Windows foi iniciado e sua janela foi localizada; a navegação completa pela interface não foi validada visualmente.
- O Android foi compilado, mas não foi executado em emulador ou celular nesta validação.
- Os avisos de atualização de Gradle, AGP e Kotlin não impediram a compilação Android.

## Executar no VS Code

Abra a pasta raiz do projeto, pressione Ctrl+Shift+D, selecione
Ponto & Escala — Windows com MySQL direto e pressione F5.
O arquivo .vscode/launch.json já contém as configurações de Windows e Android.
A tarefa de preparação inicia e verifica somente o MySQL, sem API.

## Verificação após a limpeza de arquivos — 08/12/2026

- Retirados da estrutura ativa: ios/, Referências/, .idea/, ponto_escala.iml e a migração histórica já aplicada.
- Removidos os resíduos gerados da execução web e da API em build/web e .dart_tool.
- Material de origem preservado em backups/limpeza-2026-12-08/arquivos-retirados.zip (63 arquivos).
- README atualizado com a estrutura mantida, instruções de execução, atalhos e diagramas de classes e fluxo de dados.
- Preparação do MySQL concluída com sucesso.
- Análise sem erros ou avisos; 8 informações de depreciação do Material permanecem no SDK instalado.
- Os 14 testes passaram novamente, incluindo integração no banco isolado ponto_escala_teste.
- Código das funcionalidades, banco da aplicação, credenciais, executável Windows e APK Android preservados.
- As compilações não foram repetidas nesta limpeza, pois o código executado por Windows e Android não mudou.

## Hash de senhas — 10/12/2026

- Incluída a classe SenhaSegura: bcrypt com custo 12 e salt aleatório, calculado em isolate.
- Cadastro grava somente hash; login busca pelo e-mail, verifica o hash e não o devolve à sessão.
- Senhas vazias ou acima de 72 bytes UTF-8 são recusadas, sem truncamento ou remoção de espaços.
- As 3 contas reais foram migradas em transação e seus 3 acessos foram conferidos com as senhas originais.
- Conferência antes/depois confirmou que os demais dados de usuários, pontos e escalas foram preservados.
- A repetição da migração alterou 0 senhas. A preparação do F5 executa essa conferência automaticamente.
- Dados de exemplo atualizados para conter hashes distintos; o campo senha continua VARCHAR(255).
- 20 testes passaram, incluindo 8 testes de integração no banco isolado ponto_escala_teste.
- Cobertura inclui salts distintos, senha errada, Unicode, limite em bytes, cadastro, conta inativa, migração idempotente e rollback em caso de falha.
- Análise dos arquivos de hash, banco, migração e respectivos testes: nenhum problema encontrado.
- Análise geral: sem erros ou avisos; permanecem 8 informações de depreciação do Material já existentes no SDK.
- Executável Windows de depuração recompilado com sucesso; permanecem avisos MSB8028 dos diretórios intermediários do Flutter.
- APK Android de depuração recompilado com sucesso. Os avisos de atualização de Gradle, AGP e Kotlin não impediram a compilação.
- As compilações foram verificadas; esta alteração não incluiu uma nova revisão visual das telas ou execução do APK em dispositivo.
- README e diagrama de classes atualizados. A arquitetura continua com MySQL direto e sessão local de até 12 horas.
- Os PDFs anteriores descrevem a versão sem hash; esta atualização não regenerou o material de apresentação.

## Alteração de senha no painel Equipe — 10/12/2026

- Administrador recebe um botão de alteração de senha ao lado de cada perfil.
- O formulário pede nova senha e confirmação, permite mostrar/ocultar os campos e apresenta erros sem fechar o diálogo.
- Durante a gravação, os campos e as ações ficam bloqueados para evitar envios duplicados.
- BancoDados verifica o administrador ativo e a existência da conta antes de atualizar somente o hash da senha.
- O administrador pode alterar a própria senha e a de outra conta. Funcionários não podem executar a operação.
- A troca não encerra sessões que já estavam abertas; permanece a validade local de até 12 horas.
- 27 testes passaram: 26 testes funcionais e de integração e 1 captura visual em tamanhos de desktop e celular.
- A integração utilizou somente ponto_escala_teste. As senhas das contas reais não foram alteradas nesta implementação.
- Conferência visual dos widgets em 1100x760 e 390x800, incluindo o botão na lista e o diálogo de alteração.
- Análise final sem erros ou avisos; permanecem informações de depreciação do Material no SDK instalado.
- Executável Windows e APK Android de depuração recompilados com sucesso. O APK não foi executado em dispositivo nesta verificação.
