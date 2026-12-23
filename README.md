# ESP minimalista v2

3 opções originais + 30 opções adicionais de ESP e personalização.
Menu preto e branco, arrastável, com abas ESP / ESTILO / CONFIG.

## Subir no GitHub

1. Extraia o ZIP.
2. No seu repositório IAAA, substitua `esp-minimalista.lua` por esta versão.
3. Envie também os demais arquivos se quiser documentar o repositório.
4. Confirme o commit na branch main. O nome do script permanece igual.

O endereço Raw continua igual enquanto o caminho e a branch não mudarem.
Este pacote não foi enviado ao seu repositório automaticamente.

## Uso

- Ative **Ativar ESP** e os elementos desejados na aba ESP.
- Todas as marcações começam desligadas.
- Toque nas opções numéricas ou de estilo para alternar os valores disponíveis.
- Arraste o cabeçalho para mover a janela.
- **−** minimiza para um botão ESP, que também pode ser arrastado.
- Toque no botão ESP para restaurar; **INSERT** também alterna a janela.
- **×** encerra o menu, os marcadores e as conexões.
- O ESP continua ativo ao minimizar, caso esteja ligado.

## Configuração em JSON

A aba CONFIG permite salvar/carregar durante a sessão e exportar/importar JSON.
**Salvar nesta sessão** mantém os valores ao fechar e executar o script novamente
no mesmo PlayerGui. Isso não salva um arquivo em disco nem atravessa reconexões.

Para guardar fora da sessão, exporte para o campo de texto, copie e salve o JSON.
Depois cole no campo e escolha **Importar JSON do campo**.
O arquivo `config-exemplo.json` contém os valores padrão.
Booleanos são true/false; escolhas numéricas são índices começando em 1.
Importar configurações sempre deixa **Ativar ESP** desligado.
Os filtros Ocultar aliados e Somente aliados são mutuamente exclusivos.

## Opções

As três originais são **Box**, **Nome** e **Barra de vida**.
As 30 adicionais estão listadas em `FUNCOES.md`.
São opções de visualização, filtro e personalização; não são 30 tipos de ESP.
Distâncias são medidas da câmera até HumanoidRootPart, em studs.
Nome e distância usam a etiqueta superior. Vida numérica e vida máxima
usam a etiqueta inferior; vida máxima também funciona separadamente.
A opacidade só aparece quando Preencher box está ativo.
Cor das equipes substitui a cor principal em jogadores com equipe.

## Ambiente e limites

Roblox/Luau no cliente, usando GUI nativa e dados dos personagens que já estão
replicados ao cliente. No seu projeto, use como LocalScript em
StarterPlayer > StarterPlayerScripts.
Não é compatível com Lua genérico, GameGuardian ou AndroLua.
Personagens precisam de Humanoid, Head e HumanoidRootPart.
Partes ausentes por streaming, personagens personalizados e alvos parcialmente
fora da tela podem não receber marcadores. O box usa uma estimativa 2D baseada
na cabeça e na raiz do personagem. Textos podem se sobrepor em grupos densos.

## Verificação

- Sintaxe validada com Lua 5.4; o código usa um subconjunto compatível com Luau.
- Testes locais com APIs simuladas cobriram os 33 controles, renderização,
  filtros, vida, importação inválida, câmera/personagem ausentes e limpeza.
- Não executado dentro do Roblox. Os testes simulados não validam a aparência,
  os controles por toque ou a compatibilidade com jogos específicos.

Referências das APIs: [Camera](https://create.roblox.com/docs/reference/engine/classes/Camera)
e [HttpService JSON](https://create.roblox.com/docs/reference/engine/classes/HttpService).
