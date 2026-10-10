-- verdigris — a Neovim colorscheme built from drcmda/poimandres-theme.
-- Put in ~/.config/nvim/colors/verdigris.lua, then :colorscheme verdigris
--
-- Named for the blue-green patina that forms on copper as it ages: this is
-- poimandres' palette, oxidized until it could be read. The hues are
-- upstream's; the assignment is not, and neither is the contrast. See the
-- CONTRAST section of this header.
--
-- Colors are taken verbatim from the upstream VS Code theme's source of
-- truth, src/theme.js, `base` variant:
--
--   brightYellow    #fffac2    lowerMint      #5fb3a1
--   brightMint      #5de4c7    blueishGreen  #42675a
--   lowerBlue       #89ddff    lightBlue     #add7ff
--   desaturatedBlue #91b4d5    bluishGrayBrighter #7390aa
--   hotRed          #d0679d    pink          #f087bd
--   gray            #a6accd    darkerGray    #767c9d
--   bluishGray      #506477    focus         #303340
--   bg              #1b1e28    offWhite      #e4f0fb
--   selection       #717cb4 @ 25%
--
-- SYNTAX MAPPINGS FOLLOW THE UPSTREAM tokenColors TABLE, NOT THE OBVIOUS ONES
--
-- The instinct is keyword = lightBlue, string = yellow, comment = gray.
-- Upstream disagrees on all three, and its choices are the whole reason the
-- theme reads the way it does.
--
-- TWO FAMILIES: WHAT THE LANGUAGE DEFINES, AND WHAT HOLDS A VALUE
--
-- Colors are not handed out token-class by token-class. They fall into two
-- families, and every syntax color belongs to one of them:
--
--   LANGUAGE -- the machinery. White, grey and blue only, all low-chroma
--     (Oklab 0.020-0.071), i.e. the grey ramp poimandres already defines.
--       variable        #e4f0fb  off white, the plainest thing on screen
--       flow            #d0d9ec  brightest rung: if/for/while, return,
--                                function, import -- still a keyword, but the
--                                one the eye should catch
--       function        #add7ff  light blue
--       operator        #91b4d5  desaturated blue, dulled on purpose
--       keyword         #a6accd  grey, same as the global foreground
--       type            #8489a4  grey at 75%
--
--   DATA -- the values. Poimandres' green family, and nothing else.
--       string, number, boolean, constant   #5de4c7  brightMint
--       regexp, escape                      #5fb3a1  lowerMint
--       module, namespace                   #58a08f  blueishGreen, lifted
--
-- The boundary is load-bearing, not decorative. Inside a family the steps are
-- small on purpose: two rungs of one ramp read as "same family, different
-- emphasis", which is what they are. Across the boundary they are large,
-- because chroma changes -- data greens run 0.077-0.125, language colours
-- 0.020-0.071, and the closest cross-family pair is still 0.096 apart. That
-- gap is what lets a string literal be told from `return` at a glance.
--
-- Upstream does NOT draw this line. It puts flow on mint alongside strings
-- (#5DE4c7c0 vs #5DE4C7) -- same hue, one alpha step -- which measured 0.026
-- apart in Oklab temperature: two greens, not two categories. This file had
-- that bug, and `function`/`return` were hard to tell from a string literal.
--
-- Reserved, and deliberately outside both families:
--     invalid, null/undefined, exception    #d0679d  hot rose -- the language
--       rejecting your program
--     comment, doc comment                  #c9909e  dusty rose
--     warning, search, diff-change          #fffac2  brightYellow
--
-- A second rule fell out of getting the family split wrong twice: never let
-- two adjacent rungs of one ramp collapse onto the same value. Doing so made
-- `if`/`end` identical to string literals, and then keyword grey identical to
-- type. Both were invisible in the hex and obvious on screen.
--
-- Upstream's individual choices, restated:
--
--   * keyword -> gray (#a6accd), because gray is also the global foreground.
--     Keywords recede into the same color as plain text; the language is not
--     meant to shout.
--   * type -> 75% of the keyword grey (#8489a4). Upstream dims entity.name.type
--     rather than giving types a hue of their own.
--   * storage.type and keyword.operator -> desaturatedBlue (#91b4d5). A dulled
--     blue, deliberately: these are structural, not active.
--   * string, number, and constants -> brightMint (#5de4c7).
--   * comment -> a dusty rose, deliberately NOT a grey. See the note on
--     `comment` in the palette: a grey one step below the keyword grey is only
--     0.084 away from it in Oklab and reads as dimmed code rather than as a
--     different kind of token.
--
-- hotRed (#d0679d) is not really red — it is a dark rose, and upstream uses it
-- for all of "the language is rejecting your program" at once: invalid,
-- null/undefined/false, try/catch, delete, and void. So it means "refused",
-- not merely "red". And blueishGreen is the one dark, low-chroma accent; it
-- exists upstream but reads as a shadow of the mint, and it paints module
-- names and namespaces.
--
-- NO ITALICS
--
-- Upstream sets fontStyle: italic on its base variant (there are separate
-- `noitalics` builds). This file uses no italic. Bold is used sparingly and
-- only where upstream does: markdown strong, and nowhere else. Roles are
-- otherwise separated purely by hue and lightness, which keeps the theme
-- legible in terminals whose italic glyphs are slanted synthetics rather than
-- true italics.
--
-- ONE DELIBERATE DEVIATION: terminal_color_7 (white) is offWhite #e4f0fb, not
-- upstream's #ffffff. Pure white against a #1b1e28 field is harsh at full
-- brightness, and offWhite measures 14.38:1, so nothing is lost.
--
-- CONTRAST
--
-- Upstream dims its three greys with alpha rather than with lightness:
-- comments are #767c9dB0, line numbers #767c9d50, which composite against the
-- background to 2.65:1 and 1.51:1. That is below every WCAG threshold. This
-- file takes the alpha off entirely and solves for lightness inside the same
-- hue instead, so Comment sits at 5.45:1 and the separators clear the 3:1
-- non-text floor. Hues are unchanged; the palette reads the same, it is just
-- legible.

vim.cmd.highlight("clear")
if vim.fn.exists("syntax_on") == 1 then
    vim.cmd.syntax("reset")
end
vim.o.termguicolors = true
vim.g.colors_name = "verdigris"

local p = {
    -- Surfaces. Upstream defines only `bg` and `focus`, so the intermediate
    -- fills are interpolated along the same ramp: bg -> focus -> gray.
    bg = "#1b1e28",
    bg_dark = "#16181d",
    bg1 = "#232632",
    bg2 = "#303340",
    bg3 = "#3c3f4e",
    bg4 = "#454959",

    -- `selection` is #717cb4 at 25% alpha. Composited over `bg` so Visual and
    -- CursorLine stay correct where alpha blending is unsupported.
    visual = "#30364b",

    fg = "#e4f0fb",
    fg_dim = "#a6accd",
    -- Comment is deliberately NOT a grey. Upstream uses darkerGray #767c9d, which
    -- measures 0.084 from the keyword grey #a6accd in Oklab — in practice that
    -- reads as "slightly dimmed code" rather than as a different kind of token,
    -- which is the whole complaint. Hue separates better than lightness here,
    -- so comments go dusty rose.
    --
    -- #c9909e rather than the #c98fa8 first measured: nudged ~10deg warmer so
    -- it sits 0.085 from pink and 0.098 from `reject` instead of 0.076 and
    -- 0.091. The rose family is crowded -- pink is @string.regexp/@markup and
    -- reject is the "language refused this" colour -- and rotating away from
    -- one just moved the collision to the other until the hue was pushed this
    -- far. Visually indistinguishable from #c98fa8.
    --
    -- 6.31:1, comfortably above AA, and still dimmer than keyword grey
    -- (L 0.348 vs 0.420) so comments recede rather than compete.
    comment = "#c9909e",
    -- Everything that merely wants to be quiet — inactive windows, menu
    -- extras, hidden tabs, deprecated markers — stays on the blue-grey. Those
    -- are chrome, not prose, and a rose statusline would read as an error.
    muted = "#8c92b3",
    -- LineNr is chrome and is kept well clear of `comment`. It used to share
    -- the old comment grey, which put the two 0.026 apart in Oklab — visually
    -- the same colour, and the actual source of the muddiness. Now it sits
    -- back on the blue-grey ramp, below AA at 4.07:1, which is the right trade:
    -- line numbers are positional aids, not prose, and they must not compete
    -- with either comments or code.
    line_nr = "#767c9d",
    -- Separators need only the 3:1 non-text ratio, but upstream's bluishGray
    -- is 2.72:1, so FoldColumn and SignColumn fade out entirely on some
    -- terminals. Lifted toward bluishGrayBrighter.
    line = "#5a7186",
    -- Borders need 3:1, not 4.5:1 -- they are 1px lines, not text -- but `line`
    -- clears that only on the plain background (3.28:1). On bg2, where every
    -- float and picker actually draws, it falls to 2.47:1. `line_float` is
    -- the same hue lifted to 3.39:1 so a window edge is actually visible.
    line_float = "#75869f",
    -- Tabs and other whitespace marks. These were `line`, which is also the
    -- window-separator colour -- so every indent carried a mark as loud as
    -- the chrome around the window, and the file read as striped. At 1.62:1
    -- this still shows indentation structure clearly while staying behind
    -- every other token; code is 14.38:1 and line numbers are 4.07:1.
    whitespace = "#3a4150",
    line_bright = "#7390aa",
    white = "#ffffff",

    cursor = "#303340",
    on_cursor = "#e4f0fb",

    keyword = "#a6accd",
    -- Upstream steps types DOWN from the keyword grey rather than giving them
    -- their own hue: entity.name.type and support.type are #a6accdC0, 75% of
    -- the keyword grey. This file had collapsed keyword to full #a6accd and
    -- type to #91b4d5, which left the two 0.031 apart in Oklab — the same
    -- mistake as flow-vs-string, and equally invisible in practice. #8489a4 is
    -- that 75% composited onto the background; 4.83:1, and now 0.116 from the
    -- keyword grey instead of 0.031.
    type = "#8489a4",
    -- Operator stays on the desaturated blue. Upstream gives storage.type and
    -- keyword.operator #91B4D5 while types get the dimmed grey, so the two are
    -- kept apart here too: operators are 0.125 from `type`.
    operator = "#91b4d5",
    -- Flow keywords live in the LANGUAGE family, not the data family.
    --
    -- Upstream puts flow on mint (#5DE4c7c0, 75%) alongside strings (#5DE4C7,
    -- 100%), so `function`/`return` and a string literal are one hue one step
    -- apart -- 0.026 apart in Oklab temperature, which reads as "two greens"
    -- rather than as two categories. That was this file's original bug.
    --
    -- The fix is family, not hue: everything the language defines -- keywords,
    -- control flow, types, operators, functions, variables -- sits in
    -- poimandres' white/grey/blue ramp, and everything that holds a *value*
    -- sits in its green. Flow is the brightest rung of the grey ramp (#d0d9ec,
    -- 11.73:1), because flow is where the eye should go but it is still a
    -- keyword, not data. It clears every data green by 0.136 or better.
    --
    -- No colour was invented for this. #d0d9ec is a light blue-grey in the
    -- same family as offWhite/keyword/type, which is what keeps it reading as
    -- poimandres rather than as a different theme.
    flow = "#d0d9ec",
    -- UI accent, for plugin chrome that wants to shout (pickers, prompts,
    -- notify highlights). Deliberately NOT `flow`: flow is a pale grey now, so
    -- using it as a background fill under dark text would look washed out and
    -- would put chrome on the same rung as the brightest keyword.
    accent = "#5de4c7",
    -- Directory entries in oil. Above the syntax mint on purpose: a picker is
    -- a scan surface, so folders need to separate from each other rather than
    -- recede. 8.19:1, and 0.200 from OilFile's offWhite.
    dir = "#7cc4ab",
    func = "#add7ff",
    string = "#5de4c7",
    literal = "#5de4c7",
    reject = "#d0679d",
    -- reject is tuned against the plain background (4.84:1) and collapses on
    -- the raised ones -- 3.65:1 on bg2, 3.03:1 on bg3 -- because every accent
    -- here was chosen against `bg`, not against the surfaces things are
    -- actually painted on. This is the same hue lifted toward offWhite so
    -- diagnostics stay readable inside floats, menus and virtual text.
    -- 4.50:1 even on the lightest surface.
    reject_hi = "#d797be",
    number = "#5de4c7",
    error = "#d0679d",
    warn = "#fffac2",
    info = "#89ddff",
    positive = "#5fb3a1",
    lower_mint = "#5fb3a1",
    -- Upstream blueishGreen (#42675a) is 2.63:1 — below the 3:1 large-text
    -- floor, and this paints module names and namespaces, which is body text
    -- a reader actually has to resolve. Lifted toward lowerMint along the
    -- same ramp; it stays the green shadow of the mint rather than becoming
    -- a second full-strength accent.
    blueish_green = "#58a08f",
    magenta = "#f087bd",

    cursorline_nr = "#5de4c7",
    special = "#f087bd",

    terminal = {
        "#1b1e28", "#d0679d", "#5de4c7", "#fffac2",
        "#89ddff", "#f087bd", "#89ddff", "#e4f0fb",
        "#a6accd", "#d0679d", "#5de4c7", "#fffac2",
        "#add7ff", "#f087bd", "#add7ff", "#ffffff",
    },
}

---@type table<string, vim.api.keyset.highlight>
local groups = {
    -- Editor
    Normal = { fg = p.fg_dim, bg = p.bg },
    NormalNC = { fg = p.fg_dim, bg = p.bg },
    NormalFloat = { fg = p.fg, bg = p.bg2 },
    FloatBorder = { fg = p.line_float, bg = p.bg2 },
    FloatTitle = { fg = p.fg_dim, bg = p.bg2 },
    ColorColumn = { bg = p.bg1 },
    Conceal = { fg = p.muted },
    Cursor = { fg = p.on_cursor, bg = p.cursor },
    lCursor = { fg = p.on_cursor, bg = p.cursor },
    CursorIM = { fg = p.on_cursor, bg = p.cursor },
    CursorColumn = { bg = p.bg1 },
    CursorLine = { bg = p.bg1 },
    Directory = { fg = p.blueish_green },
    EndOfBuffer = { fg = p.bg_dark },
    ErrorMsg = { fg = p.reject },
    VertSplit = { fg = p.line },
    WinSeparator = { fg = p.line },
    Folded = { fg = p.fg_dim, bg = p.bg1 },
    FoldColumn = { fg = p.line, bg = p.bg },
    SignColumn = { fg = p.line, bg = p.bg },
    -- Search highlight: the background is LIGHT (brightYellow), so the text on
    -- top must be DARK. These were offWhite on #fffac2 -- 1.09:1, i.e. the
    -- two most similar values in the whole theme pressed together, which is
    -- why the match was hard to read. Using the background colour as the
    -- foreground gives 15.60:1.
    --
    -- IncSearch and CurSearch keep their precedence over plain Search matches
    -- via bold rather than a second background colour, since there is no room
    -- left for a lighter yellow.
    Search = { fg = p.bg, bg = p.warn },
    IncSearch = { fg = p.bg, bg = p.warn, bold = true },
    CurSearch = { fg = p.bg, bg = p.warn, bold = true },
    Substitute = { fg = p.bg, bg = p.reject },
    LineNr = { fg = p.line_nr },
    LineNrAbove = { fg = p.line_nr },
    LineNrBelow = { fg = p.line_nr },
    CursorLineNr = { fg = p.cursorline_nr },
    CursorLineSign = { bg = p.bg1 },
    CursorLineFold = { bg = p.bg1 },
    MatchParen = { fg = p.warn },
    ModeMsg = { fg = p.fg_dim },
    MsgArea = { fg = p.fg },
    MsgSeparator = { fg = p.line },
    MoreMsg = { fg = p.accent },
    NonText = { fg = p.bg2 },
    Pmenu = { fg = p.fg_dim, bg = p.bg2 },
    PmenuSel = { bg = p.bg3 },
    PmenuKind = { fg = p.operator, bg = p.bg2 },
    PmenuKindSel = { fg = p.operator, bg = p.bg3 },
    PmenuExtra = { fg = p.fg_dim, bg = p.bg2 },
    PmenuExtraSel = { fg = p.fg_dim, bg = p.bg3 },
    PmenuSbar = { bg = p.bg1 },
    PmenuThumb = { bg = p.bg4 },
    Question = { fg = p.fg_dim },
    QuickFixLine = { bg = p.bg3 },
    SpecialKey = { fg = p.whitespace },
    SpellBad = { sp = p.reject, undercurl = true },
    SpellCap = { sp = p.warn, undercurl = true },
    SpellLocal = { sp = p.accent, undercurl = true },
    SpellRare = { sp = p.warn, undercurl = true },
    StatusLine = { fg = p.fg_dim, bg = p.bg2 },
    StatusLineNC = { fg = p.fg_dim, bg = p.bg2 },
    TabLine = { fg = p.fg_dim, bg = p.bg2 },
    TabLineFill = { bg = p.bg2 },
    TabLineSel = { fg = p.fg, bg = p.bg },
    Title = { fg = p.type },
    Visual = { bg = p.visual },
    VisualNOS = { bg = p.visual },
    WarningMsg = { fg = p.warn },
    Whitespace = { fg = p.whitespace },
    WildMenu = { bg = p.bg3 },
    WinBar = { fg = p.fg_dim, bg = p.bg },
    WinBarNC = { fg = p.muted, bg = p.bg },

    -- Syntax. See the header: keyword is gray on purpose, flow is mint,
    -- strings and numbers share the mint, and hotRed means "rejected".
    Comment = { fg = p.comment },
    Constant = { fg = p.literal },
    String = { fg = p.string },
    Character = { fg = p.string },
    Number = { fg = p.number },
    Boolean = { fg = p.literal },
    Float = { fg = p.number },
    Identifier = { fg = p.fg },
    Function = { fg = p.func },
    Statement = { fg = p.keyword },
    Conditional = { fg = p.flow },
    Repeat = { fg = p.flow },
    Label = { fg = p.flow },
    Operator = { fg = p.operator },
    Keyword = { fg = p.keyword },
    Exception = { fg = p.reject },
    PreProc = { fg = p.flow },
    Include = { fg = p.flow },
    Define = { fg = p.flow },
    Macro = { fg = p.fg },
    PreCondit = { fg = p.flow },
    Type = { fg = p.type, bold = true },
    StorageClass = { fg = p.type },
    Structure = { fg = p.type },
    Typedef = { fg = p.type },
    Special = { fg = p.special },
    SpecialChar = { fg = p.string },
    Tag = { fg = p.string },
    Delimiter = { fg = p.fg_dim },
    SpecialComment = { fg = p.comment },
    Debug = { fg = p.lower_mint },
    Underlined = { fg = p.func, underline = true },
    Ignore = { fg = p.line },
    Error = { fg = p.reject },
    Todo = { fg = p.bg, bg = p.warn },

    -- Diff
    DiffAdd = { fg = p.positive, bg = p.bg1 },
    DiffChange = { fg = p.warn, bg = p.bg1 },
    DiffDelete = { fg = p.reject_hi, bg = p.bg1 },
    DiffText = { fg = p.bg, bg = p.warn },
    Added = { fg = p.positive },
    Changed = { fg = p.warn },
    Removed = { fg = p.reject },

    -- Diagnostics. The four severities map to upstream's editorError,
    -- editorWarning, editorInfo and lightBulb foregrounds.
    DiagnosticError = { fg = p.reject },
    DiagnosticWarn = { fg = p.warn },
    DiagnosticInfo = { fg = p.info },
    DiagnosticHint = { fg = p.line_bright },
    DiagnosticOk = { fg = p.positive },
    DiagnosticVirtualTextError = { fg = p.reject_hi, bg = p.bg1 },
    DiagnosticVirtualTextWarn = { fg = p.warn, bg = p.bg1 },
    DiagnosticVirtualTextInfo = { fg = p.info, bg = p.bg1 },
    DiagnosticVirtualTextHint = { fg = p.fg_dim, bg = p.bg1 },
    DiagnosticVirtualTextOk = { fg = p.positive, bg = p.bg1 },
    DiagnosticUnderlineError = { sp = p.reject, undercurl = true },
    DiagnosticUnderlineWarn = { sp = p.warn, undercurl = true },
    DiagnosticUnderlineInfo = { sp = p.info, undercurl = true },
    DiagnosticUnderlineHint = { sp = p.line_bright, undercurl = true },
    DiagnosticUnderlineOk = { sp = p.positive, undercurl = true },
    DiagnosticFloatingError = { fg = p.reject_hi, bg = p.bg2 },
    DiagnosticFloatingWarn = { fg = p.warn, bg = p.bg2 },
    DiagnosticFloatingInfo = { fg = p.info, bg = p.bg2 },
    DiagnosticFloatingHint = { fg = p.fg_dim, bg = p.bg2 },
    DiagnosticFloatingOk = { fg = p.positive, bg = p.bg2 },
    DiagnosticSignError = { fg = p.reject },
    DiagnosticSignWarn = { fg = p.warn },
    DiagnosticSignInfo = { fg = p.info },
    DiagnosticSignHint = { fg = p.line_bright },
    DiagnosticSignOk = { fg = p.positive },
    DiagnosticDeprecated = { sp = p.muted, strikethrough = true },
    DiagnosticUnnecessary = { fg = p.muted },

    -- LSP
    LspReferenceText = { bg = p.bg3 },
    LspReferenceRead = { bg = p.bg3 },
    LspReferenceWrite = { bg = p.bg3 },
    LspSignatureActiveParameter = { fg = p.warn },
    LspInlayHint = { fg = p.muted, bg = p.bg1 },
    LspCodeLens = { fg = p.muted },
    LspCodeLensSeparator = { fg = p.line },
    LspInfoBorder = { fg = p.line_float, bg = p.bg2 },

    -- Treesitter
    ["@variable"] = { fg = p.fg },
    ["@variable.builtin"] = { fg = p.fg },
    ["@variable.parameter"] = { fg = p.fg },
    ["@variable.member"] = { fg = p.fg },
    ["@constant"] = { fg = p.literal },
    ["@constant.builtin"] = { fg = p.reject },
    ["@constant.macro"] = { fg = p.fg },
    ["@module"] = { fg = p.blueish_green },
    ["@module.builtin"] = { fg = p.blueish_green },
    ["@label"] = { fg = p.flow },
    ["@string"] = { fg = p.string },
    ["@string.documentation"] = { fg = p.comment },
    ["@string.regexp"] = { fg = p.lower_mint },
    ["@string.escape"] = { fg = p.lower_mint },
    ["@string.special"] = { fg = p.string },
    ["@string.special.url"] = { fg = p.func, underline = true },
    ["@character"] = { fg = p.string },
    ["@character.special"] = { fg = p.special },
    ["@boolean"] = { fg = p.literal },
    ["@number"] = { fg = p.number },
    ["@number.float"] = { fg = p.number },
    ["@type"] = { fg = p.type },
    ["@type.builtin"] = { fg = p.type },
    ["@type.definition"] = { fg = p.func },
    ["@attribute"] = { fg = p.type },
    ["@attribute.builtin"] = { fg = p.type },
    ["@property"] = { fg = p.fg },
    ["@function"] = { fg = p.func },
    ["@function.builtin"] = { fg = p.func },
    ["@function.call"] = { fg = p.func },
    ["@function.macro"] = { fg = p.fg },
    ["@function.method"] = { fg = p.func },
    ["@function.method.call"] = { fg = p.func },
    -- Upstream does not define @constructor at all; this was inherited from
    -- Neovim's own default, which links it to Title. It was painted `flow`
    -- (mint), which was wrong twice over: braces are punctuation, not control
    -- flow, and in Lua the query captures table-constructor `{}` as
    -- @constructor (queries/lua/highlights.scm) while Go's query does not
    -- capture braces that way at all. So the same `{` looked green in Lua and
    -- grey in Go, purely from the query. Matched to @punctuation.bracket so
    -- braces are one color in every language.
    ["@constructor"] = { fg = p.fg_dim },
    ["@operator"] = { fg = p.operator },
    ["@keyword"] = { fg = p.keyword },
    ["@keyword.coroutine"] = { fg = p.keyword },
    ["@keyword.function"] = { fg = p.flow },
    ["@keyword.operator"] = { fg = p.operator },
    ["@keyword.import"] = { fg = p.flow },
    ["@keyword.type"] = { fg = p.type },
    ["@keyword.modifier"] = { fg = p.keyword },
    ["@keyword.repeat"] = { fg = p.flow },
    ["@keyword.return"] = { fg = p.flow },
    ["@keyword.debug"] = { fg = p.lower_mint },
    ["@keyword.exception"] = { fg = p.reject },
    ["@keyword.conditional"] = { fg = p.flow },
    ["@keyword.directive"] = { fg = p.flow },
    ["@punctuation.delimiter"] = { fg = p.fg_dim },
    ["@punctuation.bracket"] = { fg = p.fg_dim },
    ["@punctuation.special"] = { fg = p.flow },
    ["@comment"] = { fg = p.comment },
    ["@comment.documentation"] = { fg = p.comment },
    ["@comment.error"] = { fg = p.bg, bg = p.reject },
    ["@comment.warning"] = { fg = p.bg, bg = p.warn },
    ["@comment.todo"] = { fg = p.bg, bg = p.warn },
    ["@comment.note"] = { fg = p.bg, bg = p.info },
    ["@markup.strong"] = { fg = p.line_bright, bold = true },
    ["@markup.italic"] = { fg = p.line_bright },
    ["@markup.strikethrough"] = { strikethrough = true },
    ["@markup.underline"] = { fg = p.line_bright, underline = true },
    ["@markup.heading"] = { fg = p.string },
    ["@markup.heading.1"] = { fg = p.string },
    ["@markup.heading.2"] = { fg = p.string },
    ["@markup.heading.3"] = { fg = p.string },
    ["@markup.heading.4"] = { fg = p.string },
    ["@markup.heading.5"] = { fg = p.string },
    ["@markup.heading.6"] = { fg = p.string },
    ["@markup.quote"] = { fg = p.line_bright },
    ["@markup.math"] = { fg = p.warn },
    ["@markup.link"] = { fg = p.info },
    ["@markup.link.label"] = { fg = p.info },
    ["@markup.link.url"] = { fg = p.func, underline = true },
    ["@markup.raw"] = { fg = p.string },
    ["@markup.raw.block"] = { fg = p.func },
    ["@markup.list"] = { fg = p.fg_dim },
    ["@markup.list.checked"] = { fg = p.positive },
    ["@markup.list.unchecked"] = { fg = p.line_bright },
    ["@diff.plus"] = { fg = p.positive },
    ["@diff.minus"] = { fg = p.reject },
    ["@diff.delta"] = { fg = p.warn },
    ["@tag"] = { fg = p.string },
    ["@tag.builtin"] = { fg = p.string },
    ["@tag.attribute"] = { fg = p.func },
    ["@tag.delimiter"] = { fg = p.fg_dim },

    -- Per-filetype LSP semantic tokens are added below.

    -- mini.icons
    MiniIconsBlue = { fg = p.lower_mint },
    MiniIconsAzure = { fg = p.accent },
    MiniIconsCyan = { fg = p.accent },
    MiniIconsGreen = { fg = p.positive },
    MiniIconsGrey = { fg = p.line_bright },
    MiniIconsOrange = { fg = p.warn },
    MiniIconsPurple = { fg = p.func },
    MiniIconsRed = { fg = p.reject },
    MiniIconsYellow = { fg = p.warn },

    -- mini.statuscolumn
    MiniStatuscolumnDim = { fg = p.muted, bg = p.bg },
    MiniStatuscolumnDimCursor = { fg = p.muted, bg = p.bg1 },
    MiniStatuscolumnSep = { fg = p.line },
    MiniStatuscolumnSepCursor = { fg = p.cursorline_nr },

    -- mini.statusline
    MiniStatuslineDevinfo = { fg = p.fg_dim, bg = p.bg2 },
    MiniStatuslineFileinfo = { fg = p.fg, bg = p.bg2 },
    MiniStatuslineFilename = { fg = p.fg, bg = p.bg2 },
    MiniStatuslineInactive = { fg = p.fg_dim, bg = p.bg2 },
    MiniStatuslineModeNormal = { fg = p.bg, bg = p.fg_dim },
    MiniStatuslineModeInsert = { fg = p.bg, bg = p.positive },
    MiniStatuslineModeVisual = { fg = p.bg, bg = p.warn },
    MiniStatuslineModeReplace = { fg = p.bg, bg = p.reject },
    MiniStatuslineModeCommand = { fg = p.bg, bg = p.info },
    MiniStatuslineModeOther = { fg = p.bg, bg = p.special },

    -- mini.tabline
    --
    -- mini.tabline's own defaults are good enough for every state except one,
    -- so only that one is defined here. mini.tabline sets the rest with
    -- `default = true`, so leaving them unset lets its links apply:
    --
    --   Visible / Hidden        -> TabLineSel / TabLine
    --   ModifiedCurrent/Visible -> StatusLine
    --   ModifiedHidden          -> StatusLineNC
    --   Tabpagesection          -> Search
    --   Fill                    -> Normal
    --
    --   Current -> TabLineSel (its default), PLUS an underline
    --
    -- mini.tabline maps buffers as: current buffer -> Current, else
    -- bufwinnr > 0 -> Visible, else Hidden, prefixing Modified. So Current and
    -- Visible resolve to the *same* group by default and are indistinguishable;
    -- the underline is what separates the tab you are actually typing in from
    -- the one merely open in the other split. That is the whole reason this
    -- entry exists.
    --
    -- Written as explicit attributes rather than { link = "TabLineSel",
    -- underline = true }: a link stores the underline but link resolution can
    -- shadow it, and this needs to actually render. The colours mirror
    -- TabLineSel (fg offWhite on bg) so it is visually unchanged apart from
    -- the underline.
    MiniTablineCurrent = { fg = p.fg, bg = p.bg, underline = true },

    -- mini.cmdline
    MiniCmdline = { fg = p.fg, bg = p.bg },
    MiniCmdlinePeekNormal = { fg = p.fg, bg = p.bg2 },
    MiniCmdlinePeekBorder = { fg = p.line_float, bg = p.bg2 },
    MiniCmdlinePeekTitle = { fg = p.accent, bg = p.bg2 },
    MiniCmdlinePeekLineNr = { fg = p.fg_dim, bg = p.bg2 },
    MiniCmdlinePeekSep = { fg = p.line_float, bg = p.bg2 },
    MiniCmdlinePeekSign = { fg = p.line_float, bg = p.bg2 },

    -- mini.completion
    MiniCompletionActiveParameter = { bg = p.bg3 },

    -- mini.pick
    MiniPickNormal = { fg = p.fg, bg = p.bg2 },
    MiniPickBorder = { fg = p.line_float, bg = p.bg2 },
    MiniPickBorderBusy = { fg = p.warn, bg = p.bg2 },
    MiniPickBorderText = { fg = p.accent, bg = p.bg2 },
    MiniPickHeader = { fg = p.bg, bg = p.accent },
    MiniPickHeaderNormal = { fg = p.bg, bg = p.accent },
    MiniPickHeaderBorder = { fg = p.line_float, bg = p.bg2 },
    MiniPickMatchCurrent = { fg = p.warn },
    MiniPickMatchMarked = { fg = p.positive },
    MiniPickMatchRanges = { fg = p.warn },
    MiniPickNormalNC = { fg = p.fg_dim, bg = p.bg2 },
    MiniPickPreview = { fg = p.fg, bg = p.bg1 },
    MiniPickPreviewLine = { bg = p.bg2 },
    MiniPickPreviewRegion = { bg = p.bg2 },
    MiniPickPrompt = { fg = p.fg, bg = p.bg2 },
    MiniPickPromptCaret = { fg = p.bg, bg = p.accent },
    MiniPickPromptPrefix = { fg = p.accent, bg = p.bg2 },
    MiniPickSelected = { bg = p.bg3 },
    MiniPickSelectedCurrent = { bg = p.bg3 },
    MiniPickIconDirectory = { fg = p.accent },
    MiniPickIconFile = { fg = p.fg },
    MiniPickCursor = { fg = p.on_cursor, bg = p.cursor },
    MiniPickInput = { fg = p.fg },

    -- mini.notify
    MiniNotifyNormal = { fg = p.fg, bg = p.bg2 },
    MiniNotifyBorder = { fg = p.line_float, bg = p.bg2 },
    MiniNotifyTitle = { fg = p.fg, bg = p.bg2 },
    MiniNotifyHighlight = { fg = p.accent, bg = p.bg3 },
    MiniNotifyLspProgress = { fg = p.func, bg = p.bg2 },
    MiniNotifyERRORBorder = { fg = p.line_float, bg = p.bg2 },
    MiniNotifyWARNBorder = { fg = p.warn, bg = p.bg2 },
    MiniNotifyINFOBorder = { fg = p.info, bg = p.bg2 },
    MiniNotifyDEBUGBorder = { fg = p.line_float, bg = p.bg2 },
    MiniNotifyTRACEBorder = { fg = p.special, bg = p.bg2 },
    MiniNotifyERRORIcon = { fg = p.reject },
    MiniNotifyWARNIcon = { fg = p.warn },
    MiniNotifyINFOIcon = { fg = p.info },
    MiniNotifyDEBUGIcon = { fg = p.line_bright },
    MiniNotifyTRACEIcon = { fg = p.special },
    MiniNotifyERRORTitle = { fg = p.reject },
    MiniNotifyWARNTitle = { fg = p.warn },
    MiniNotifyINFOTitle = { fg = p.info },
    MiniNotifyDEBUGTitle = { fg = p.line_bright },
    MiniNotifyTRACETitle = { fg = p.special },

    -- mini.clue
    MiniClueBorder = { fg = p.line_float, bg = p.bg2 },
    MiniClueTitle = { fg = p.accent, bg = p.bg2 },
    MiniClueDescGroup = { fg = p.warn },
    MiniClueDescSingle = { fg = p.fg },
    MiniClueNextKey = { fg = p.fg },
    MiniClueNextKeyWithPostkeys = { fg = p.func },
    MiniClueSeparator = { fg = p.line },
    MiniClueHighlight = { fg = p.warn },

    -- mini.hipatterns
    --
    -- Underline only, text unchanged: same idiom as DiagnosticUnderline*,
    -- sp colours the underline, fg inherits the underlying syntax.
    MiniHipatternsFixme = { sp = p.reject, underline = true },
    MiniHipatternsHack = { sp = p.warn, underline = true },
    MiniHipatternsNote = { sp = p.accent, underline = true },
    MiniHipatternsTodo = { sp = p.positive, underline = true },

    -- mini.indentscope
    MiniIndentscopeSymbol = { fg = p.type },
    MiniIndentscopeSymbolOff = { fg = p.line },

    -- mini.surround
    MiniSurroundHighlight = { bg = p.bg3 },

    -- mini.ai
    MiniAiInput = { fg = p.fg },

    -- oil
    --
    -- These were inherited before, not themed: OilDir fell through to
    -- Directory (#58a08f, 5.42:1) and OilFile had no link at all, so it
    -- picked up Normal (#a6accd, 7.45:1). Both were mid-value and neither
    -- read as a listing.
    --
    -- A file list is a scan surface, so entries need to separate from *each
    -- other*, which is a different requirement from the two-family syntax
    -- rule: picking a file is not reading code. So OilFile takes the top of
    -- the ramp -- offWhite, 14.38:1, the most legible thing in the theme --
    -- and OilDir a brighter green at 8.19:1, 0.200 from it.
    OilNormal = { fg = p.fg },
    OilFile = { fg = p.fg },
    OilDir = { fg = p.dir },
    OilDirIcon = { fg = p.dir },
    OilSocket = { fg = p.dir },
    OilLink = { fg = p.flow },
    OilLinkTarget = { fg = p.muted },
    OilHidden = { fg = p.line },
    OilEmpty = { fg = p.muted },
    OilDirty = { fg = p.warn },
    OilTrash = { fg = p.reject },
    OilTrashSourcePath = { fg = p.comment },
    OilOrphanLink = { fg = p.muted },
    OilOrphanLinkTarget = { fg = p.muted },
    OilDelete = { fg = p.reject },
    OilMove = { fg = p.warn },
    OilCopy = { fg = p.info },
    OilCreate = { fg = p.positive },
    OilRestore = { fg = p.positive },
    OilPurge = { fg = p.reject },
    OilChange = { fg = p.muted },
    OilVtext = { fg = p.muted },
    OilEnter = { bg = p.bg1 },
    OilPreviewCursor = { bg = p.bg1 },
}

-- LSP semantic tokens, per filetype.
--
-- Neovim 0.12 paints semantic tokens using ONLY the per-filetype group names
-- (`@lsp.type.<type>.<ft>`, `@lsp.mod.<mod>.<ft>`,
-- `@lsp.typemod.<type>.<mod>.<ft>`). There is no fallback to the generic
-- `@lsp.type.<type>`, so defining those alone leaves semantic highlighting
-- completely inert. Highlight group names cannot be wildcarded either, so
-- every filetype is spelled out below.
--
-- `@lsp.mod.*` is painted one priority above `@lsp.type.*`, which is enough to
-- carry both colour changes and decorations, so `@lsp.typemod.*` combinations
-- are deliberately not generated (that would be 22 x 4 groups per filetype).
local lsp_base = {
    namespace = { fg = p.blueish_green },
    type = { fg = p.type },
    class = { fg = p.type },
    enum = { fg = p.type },
    interface = { fg = p.type },
    struct = { fg = p.type },
    typeParameter = { fg = p.type },
    parameter = { fg = p.fg },
    variable = { fg = p.fg },
    property = { fg = p.fg },
    enumMember = { fg = p.literal },
    event = { fg = p.flow },
    ["function"] = { fg = p.func },
    method = { fg = p.func },
    macro = { fg = p.fg },
    keyword = { fg = p.keyword },
    modifier = { fg = p.operator },
    -- Semantic-token comments match treesitter `@comment`, so a file is not
    -- half one color and half another depending on whether the LSP attached.
    comment = { fg = p.comment },
    string = { fg = p.string },
    number = { fg = p.number },
    regexp = { fg = p.special },
    operator = { fg = p.operator },
    decorator = { fg = p.warn },
}

local lsp_mods = {
    deprecated = { strikethrough = true },
    readonly = { fg = p.muted },
    documentation = { fg = p.muted },
    defaultLibrary = { fg = p.muted },
}

-- Filetypes that take the base treatment unchanged.
local lsp_fts = {
    "json",
    "jsonc",
    "html",
    "typst",
    "c",
    "c.doxygen",
    "cpp",
    "cpp.doxygen",
    "objc",
    "objcpp",
    "cuda",
    "yaml",
    "yaml.docker-compose",
    "yaml.gitlab",
    "yaml.helm-values",
    "javascript",
    "javascriptreact",
    "typescript",
    "typescriptreact",
    "rust",
    "lua",
    "python",
    "bash",
    "sh",
    "css",
    "scss",
    "less",
    "go",
    "gomod",
    "gowork",
    "gotmpl",
}

do
    for _, ft in ipairs(lsp_fts) do
        for typ, attrs in pairs(lsp_base) do
            groups["@lsp.type." .. typ .. "." .. ft] = attrs
        end
        for mod, attrs in pairs(lsp_mods) do
            groups["@lsp.mod." .. mod .. "." .. ft] = attrs
        end
    end
end

for group, opts in pairs(groups) do
    vim.api.nvim_set_hl(0, group, opts)
end

for i, hex in ipairs(p.terminal) do
    vim.g["terminal_color_" .. (i - 1)] = hex
end

-- `background` is intentionally never assigned here: this theme is dark-only,
-- so `:set background=light` re-sources the file and paints the same palette.
