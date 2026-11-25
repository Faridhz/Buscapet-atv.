# Login e desempenho Web

Use ABRIR_WEB.ps1 ou execute a configuração **buscaPET Web (localhost:8080)** no VS Code. Abra http://localhost:8080 no seu perfil habitual do Chrome. Na Web, esse mesmo endereço e perfil são necessários para reencontrar os dados salvos.

Fechar e reabrir o app mantém os dados locais e a sessão. O botão **Sair** encerra somente a sessão. Depois de entrar na mesma conta, as mudanças continuam disponíveis. No Android, atualize a instalação existente para conservar os dados. Limpar o armazenamento do navegador ou do app, ou desinstalar o app, pode apagar os dados locais.

Contas são locais à combinação de navegador, perfil, protocolo, host e porta. Uma conta criada no emulador não aparece na Web. Contas criadas em uma porta temporária anterior continuam associadas àquela origem: não foram migradas automaticamente. Para recuperar uma conta antiga, abra o mesmo endereço e perfil em que foi cadastrada; não limpe o armazenamento. A senha deve ser digitada exatamente e o login usa e-mail.

Não é possível determinar pelo código qual porta/perfil guardou uma conta específica. Não foi apagada nenhuma conta nesta revisão.

Melhorias: montagem de abas sob demanda, gravação apenas de coleções alteradas, bloqueio de login repetido durante processamento e mensagem para falhas no armazenamento. Fotos grandes incorporadas ainda podem atingir a quota do navegador. Este protótipo não substitui autenticação de produção.
