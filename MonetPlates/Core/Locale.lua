local MP = _G.MonetPlates

-- Textos em inglês são a chave; este dicionário traz o português (BR)
local PT = {
    -- categorias e abas
    ["General Options"] = "Opções gerais", ["Friendly Player"] = "Jogador aliado", ["Friendly NPC"] = "NPC aliado",
    ["Enemy Player"] = "Jogador inimigo", ["Enemy NPC"] = "NPC inimigo", ["Target"] = "Alvo",
    ["General"] = "Geral", ["Font & Language"] = "Fonte e idioma", ["Stacking"] = "Stacking",
    ["Mode"] = "Modo", ["Health"] = "Vida", ["Cast Bar"] = "Cast bar", ["Auras"] = "Auras", ["Name"] = "Nome",
    ["Level"] = "Nível", ["Health Text"] = "Texto de vida", ["Icons"] = "Ícones", ["Threat"] = "Ameaça",
    ["Highlight"] = "Destaque",
    -- cabeçalhos
    ["Behavior"] = "Comportamento", ["Health bar"] = "Barra de vida", ["Colors by reaction"] = "Cores por reação",
    ["Cast bar"] = "Cast bar", ["Spell icon"] = "Ícone da magia", ["Spell name"] = "Nome da magia",
    ["Cast time"] = "Tempo de cast", ["Filters"] = "Filtros", ["Blacklist"] = "Blacklist", ["Appearance"] = "Aparência",
    ["Time left"] = "Tempo restante", ["Stacks"] = "Pilhas", ["Health text"] = "Texto de vida",
    ["Raid marker"] = "Marcador de raid", ["Elite / boss"] = "Elite / chefe", ["Threat coloring"] = "Cor por ameaça",
    ["Colors (DPS)"] = "Cores (DPS)", ["Colors (Tank)"] = "Cores (Tank)", ["Click area"] = "Área clicável",
    ["Font"] = "Fonte", ["Language"] = "Idioma", ["Nameplate stacking"] = "Nameplate stacking",
    ["Target nameplate"] = "Nameplate do alvo", ["Target border"] = "Borda do alvo", ["Target arrows"] = "Setas do alvo",
    ["Mouseover"] = "Mouseover",
    -- gerais
    ["Enable"] = "Ativar", ["Shadow"] = "Sombra", ["Size"] = "Tamanho", ["Outline"] = "Contorno", ["Color"] = "Cor",
    ["Position X"] = "Posição X", ["Position Y"] = "Posição Y", ["Max width (0 = none)"] = "Largura máxima (0 = sem limite)",
    ["None"] = "Nenhum", ["Thick outline"] = "Contorno grosso", ["Monochrome"] = "Monocromático",
    ["Custom color"] = "Cor personalizada", ["By reaction"] = "Por reação", ["By class"] = "Por classe", ["Bar color"] = "Cor da barra",
    ["Color mode"] = "Modo de cor", ["Format"] = "Formato", ["Difficulty (game)"] = "Dificuldade (jogo)",
    ["Percentage"] = "Porcentagem", ["Current"] = "Atual", ["Current / max"] = "Atual / máximo", ["Current - %"] = "Atual - %",
    ["Left"] = "Esquerda", ["Right"] = "Direita", ["Center"] = "Centro", ["Side"] = "Lado", ["Alignment"] = "Alinhamento",
    ["Remaining"] = "Restante", ["Remaining / total"] = "Restante / total", ["Off"] = "Desligado",
    -- modo
    ["Show this nameplate type"] = "Mostrar este tipo de nameplate", ["Name only"] = "Somente o nome",
    ["Name only hides the bars, level, icons, cast bar and auras. The name uses class colors (players) or reaction colors (NPCs)."] =
        "Somente o nome esconde as barras, nível, ícones, cast bar e auras. O nome usa cor de classe (jogadores) ou de reação (NPCs).",
    ["Scale (this type)"] = "Escala (este tipo)", ["Restore this type"] = "Restaurar este tipo",
    -- vida
    ["Width"] = "Largura", ["Height"] = "Altura", ["Texture"] = "Textura", ["Background texture"] = "Textura do fundo",
    ["Background color"] = "Cor do fundo", ["Border"] = "Borda", ["Border thickness"] = "Espessura da borda",
    ["Border color"] = "Cor da borda", ["Hostile"] = "Hostil", ["Neutral"] = "Neutro", ["Friendly player"] = "Jogador aliado",
    ["Tapped"] = "Tapped (de outro jogador)", ["Restore Health"] = "Restaurar Vida",
    -- cast
    ["Width (0 = health width)"] = "Largura (0 = igual à vida)", ["Distance from health bar"] = "Distância da barra de vida",
    ["Cast color"] = "Cor do cast", ["Uninterruptible cast"] = "Cast não interrompível", ["Show icon"] = "Mostrar ícone",
    ["Distance from bar"] = "Distância da barra",
    ["The spell name only shows on the target and mouseover (3.3.5 limitation)."] =
        "O nome da magia só aparece no alvo e no mouseover (limitação do 3.3.5).",
    ["Restore Cast Bar"] = "Restaurar Cast bar",
    -- auras
    ["The target, mouseover and focus are read directly. Other units come from the combat log."] =
        "Alvo, mouseover e focus são lidos direto do jogo. Os demais vêm do combat log.",
    ["Enable auras"] = "Ativar auras", ["Show debuffs"] = "Mostrar debuffs", ["Show buffs"] = "Mostrar buffs",
    ["Only my debuffs"] = "Somente meus debuffs", ["Only my buffs"] = "Somente meus buffs", ["Hide auras without duration"] = "Esconder auras sem duração",
    ["Max duration (0 = none)"] = "Duração máxima (0 = sem limite)", ["Max icons"] = "Máximo de ícones",
    ["Icon size"] = "Tamanho do ícone", ["Icon spacing"] = "Espaço entre ícones",
    ["Color border by debuff type"] = "Borda colorida por tipo de debuff", ["Show cooldown animation"] = "Mostrar animação de cooldown",
    ["Restore Auras"] = "Restaurar Auras", ["Spell name or ID"] = "Nome ou ID da magia", ["Blacklist empty"] = "Blacklist vazia",
    ["Add"] = "Adicionar", ["Remove"] = "Remover",
    -- textos
    ["Restore Name"] = "Restaurar Nome", ["Restore Level"] = "Restaurar Nível", ["Restore Health Text"] = "Restaurar Texto de vida",
    ["Restore Icons"] = "Restaurar Ícones",
    -- presets
    ["Position preset"] = "Posição (preset)", ["Custom"] = "Personalizado", ["Top left"] = "Topo esquerda", ["Top"] = "Topo",
    ["Top right"] = "Topo direita", ["Left (outside)"] = "Esquerda (fora)", ["Right (outside)"] = "Direita (fora)",
    ["Bottom left"] = "Baixo esquerda", ["Bottom"] = "Baixo", ["Bottom right"] = "Baixo direita",
    ["Inside left"] = "Dentro esquerda", ["Inside right"] = "Dentro direita",
    -- ameaça
    ["Mode"] = "Modo", ["DPS / Healer"] = "DPS / Healer", ["Aggro on you"] = "Aggro em você", ["Gaining aggro"] = "Ganhando aggro",
    ["Low threat"] = "Ameaça baixa", ["Secure aggro"] = "Aggro seguro", ["Losing aggro"] = "Perdendo aggro", ["No aggro"] = "Sem aggro",
    ["Restore Threat"] = "Restaurar Ameaça",
    -- geral
    ["Freeze the nameplate under the mouse (stacking)"] = "Congelar a nameplate sob o mouse (stacking)",
    ["Same states as ElvUI: secure aggro, unsecure, gaining/losing and no aggro. The target and mouseover use the unit threat API; other plates use the game's threat glow."] =
        "Mesmos estados do ElvUI: aggro seguro, inseguro, ganhando/perdendo e sem aggro. Alvo e mouseover usam a API de ameaça da unidade; as demais plates usam o brilho de ameaça do jogo.",
    ["Automatic (tank if in tank form)"] = "Automático (tank se estiver em forma de tank)",
    ["Good (tank: secure aggro / dps: no aggro)"] = "Bom (tank: aggro seguro / dps: sem aggro)", ["Good transition"] = "Transição boa",
    ["Bad transition"] = "Transição ruim", ["Bad (tank: no aggro / dps: has aggro)"] = "Ruim (tank: sem aggro / dps: com aggro)",
    ["Colors the health bar by aggro percentage. Exact for the target and mouseover; other plates use the game's threat glow."] =
        "Colore a barra de vida pela porcentagem de aggro. Exato no alvo e no mouseover; as demais plates usam o brilho de ameaça do jogo.",
    ["Minimum aggro % to color"] = "Aggro mínimo (%) para colorir", ["Only while in combat"] = "Somente em combate",
    ["Colors (DPS / Healer)"] = "Cores (DPS / Healer)", ["0% aggro"] = "0% de aggro", ["50% aggro"] = "50% de aggro", ["100% aggro"] = "100% de aggro",
    ["Profile loaded: "] = "Perfil carregado: ", ["Settings copied from: "] = "Configurações copiadas de: ",
    ["Profile created: "] = "Perfil criado: ", ["Profile renamed: "] = "Perfil renomeado: ", ["Profile deleted: "] = "Perfil excluído: ",
    ["Profile imported: "] = "Perfil importado: ",
    ["New profile"] = "Novo perfil", ["Rename profile"] = "Renomear perfil", ["Delete profile"] = "Excluir perfil",
    ["Export profile"] = "Exportar perfil", ["Import profile"] = "Importar perfil", ["New name"] = "Novo nome",
    ["This profile will be deleted:"] = "Este perfil será excluído:", ["Create"] = "Criar", ["Generate"] = "Gerar", ["Close"] = "Fechar",
    ["Export"] = "Exportar",
    ["Profile name (saved inside the string)"] = "Nome do perfil (salvo dentro da string)",
    ["Profile name (optional, otherwise uses the name in the string)"] = "Nome do perfil (opcional; senão usa o nome da string)",
    ["Select all (Ctrl+A) and copy (Ctrl+C):"] = "Selecione tudo (Ctrl+A) e copie (Ctrl+C):",
    ["Paste the string here (Ctrl+V):"] = "Cole a string aqui (Ctrl+V):", ["Error: "] = "Erro: ",
    ["Elite icon"] = "Ícone de elite", ["Show boss skull (level ??)"] = "Mostrar caveira de chefe (nível ??)", ["Gold star"] = "Estrela dourada", ["Silver star"] = "Estrela prata", ["Winged star"] = "Estrela alada", ["Star (marker)"] = "Estrela (marcador)", ["Skull"] = "Caveira",
    ["Diamond"] = "Diamante", ["Circle"] = "Círculo", ["Triangle"] = "Triângulo", ["Square"] = "Quadrado", ["Moon"] = "Lua",
    ["Cross"] = "Cruz", ["Native (dragon)"] = "Original (dragão)", ["Boss skull"] = "Caveira de chefe",
    ["Show decimals below (s, 0 = never)"] = "Mostrar casas decimais abaixo de (s, 0 = nunca)", ["Decimals"] = "Casas decimais",
    ["1 (0.1)"] = "1 (0,1)", ["2 (0.01)"] = "2 (0,01)", ["3 (0.001 ms)"] = "3 (0,001 ms)",
    ["Colors"] = "Cores", ["Health bar colors by reaction, shared by all nameplate types."] = "Cores da barra de vida por reação, iguais para todos os tipos de nameplate.",
    ["Restore Colors"] = "Restaurar Cores",
    ["Profiles"] = "Perfis", ["Active profile"] = "Perfil ativo", ["Copy settings from"] = "Copiar configurações de",
    ["Profile name"] = "Nome do perfil", ["New"] = "Novo", ["Rename"] = "Renomear", ["Delete"] = "Excluir", ["Import"] = "Importar",
    ["Export current profile"] = "Exportar perfil atual",
    ["Export / import (copy or paste the string below)"] = "Exportar / importar (copie ou cole a string abaixo)",
    ["Import uses the name inside the string, or the name typed above."] = "A importação usa o nome que vem na string, ou o nome digitado acima.",
    ["Enter a profile name."] = "Digite um nome para o perfil.", ["A profile with that name already exists."] = "Já existe um perfil com esse nome.",
    ["Invalid string (it must start with MPv1:)."] = "String inválida (deve começar com MPv1:).",
    ["Corrupted or incomplete string."] = "String corrompida ou incompleta.", ["Error"] = "Erro",
    ["You cannot delete the only profile."] = "Não é possível excluir o único perfil.",
    ["Exported. Press Ctrl+C to copy."] = "Exportado. Pressione Ctrl+C para copiar.",
    ["Enable MonetPlates"] = "Ativar MonetPlates", ["Class colors (players already seen)"] = "Cor de classe (jogadores já vistos)",
    ["Global scale"] = "Escala global", ["Vertical offset"] = "Deslocamento vertical",
    ["Click width (0 = game default)"] = "Largura clicável (0 = padrão do jogo)",
    ["Click height (0 = game default)"] = "Altura clicável (0 = padrão do jogo)",
    ["Tall bosses (enlarges the WorldFrame)"] = "Bosses altos (aumenta o WorldFrame)", ["Restore General"] = "Restaurar Geral",
    ["General font"] = "Fonte geral", ["Apply general font to all texts"] = "Aplicar a fonte geral a todos os textos",
    -- stacking
    ["Enable stacking"] = "Ativar stacking", ["Stack friendly nameplates too"] = "Empilhar também as nameplates aliadas",
    ["Stack auras too (auras push other plates)"] = "Auras também empilham (auras empurram outras nameplates)", ["Vertical spacing"] = "Espaço vertical", ["Horizontal overlap (factor)"] = "Sobreposição horizontal (fator)",
    ["Smoothing speed"] = "Velocidade de suavização", ["Max offset"] = "Deslocamento máximo", ["Restore Stacking"] = "Restaurar Stacking",
    -- alvo
    ["Target scale"] = "Escala do alvo", ["Target opacity"] = "Opacidade do alvo",
    ["Other plates opacity (with target)"] = "Opacidade das demais (com alvo)",
    ["Keep the target nameplate on screen"] = "Manter a nameplate do alvo na tela", ["Screen margin"] = "Margem da tela",
    ["The target uses only this border (the normal border is hidden)."] = "O alvo usa só esta borda (a borda normal some).",
    ["Target highlight border"] = "Borda de destaque no alvo", ["Thickness"] = "Espessura",
    ["Show arrows  > Name <"] = "Mostrar setas  > Nome <", ["Style"] = "Estilo", ["Attach to"] = "Ancorar em",
    ["Health bar"] = "Barra de vida", ["Distance"] = "Distância", ["Arrow color"] = "Cor das setas",
    ["Mouseover highlight"] = "Realce no mouseover", ["Restore Highlight"] = "Restaurar Destaque",
    ["> Name <"] = "> Nome <", [">> Name <<"] = ">> Nome <<", ["[ Name ]"] = "[ Nome ]", ["- Name -"] = "- Nome -", ["< Name >"] = "< Nome >",
    -- janela
    ["Restore defaults"] = "Restaurar padrões", ["Preview"] = "Preview", ["Live preview"] = "Preview ao vivo",
}

function MP:L(s)
    if self.db and self.db.general.lang == "ptBR" then return PT[s] or s end
    return s
end
