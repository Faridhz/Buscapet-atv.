# Organização dos conteúdos

- Buscas: anúncios de desaparecidos e encontrados, com filtros, mapa e avistamentos.
- Pets: mural social de fotos de animais, sem criar anúncio de busca.
- Perfil > Fotos dos meus pets: galeria do tutor, com seleção, prévia e salvamento.
- Comunidade: cuidados, adoção, campanhas e novidades; os posts antigos de busca permanecem armazenados, mas não se misturam ao feed profissional.

Conversão autorizada: anúncios antigos com status `reunited` são lidos como Encontrado. O valor legado é mantido apenas para compatibilidade interna; não há opção de reencontro na interface.

Migração de avatares: apenas IDs demonstrativos com foto vazia ou proveniente de assets/demo/pets recebem imagem de pessoas. Fotos enviadas pelos usuários reais são preservadas.

Os três exemplos da galeria têm fotos distintas. O formulário rejeita o mesmo identificador de imagem já publicado. Não há reconhecimento visual: duas cópias diferentes do mesmo arquivo enviadas no Android podem ter caminhos diferentes. Não se troca silenciosamente uma foto real por outro animal.

Testes: login/cadastro após reabertura, persistência da imagem incorporada e do tutor da galeria, distinção entre fotos demonstrativas; testes de lupa e layout existentes. A seleção pelo diálogo nativo e a navegação completa ainda precisam de conferência manual.
