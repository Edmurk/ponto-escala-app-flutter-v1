# Validação da versão acadêmica

Verificação concluída em 08/12/2026.

## Arquitetura

- Aplicativo Flutter com acesso direto ao MySQL/MariaDB.
- API HTTP, JWT e bcrypt removidos do código ativo.
- Senhas da aplicação em texto simples no campo usuarios.senha.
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
