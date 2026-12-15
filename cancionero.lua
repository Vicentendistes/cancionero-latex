-- cancionero.lua
-- Motor Lua para ordenamiento de índice, agrupación y transposición automática de acordes.
-- Compatible con LuaLaTeX (local y Overleaf).

local M = {}

M.songs = {}
M.current_category_id = 0
M.ordered = {}

-- ============================================================================
-- 1. NORMALIZACIÓN Y ORDENAMIENTO EN ESPAÑOL
-- ============================================================================

local accent_map = {
  ["Á"] = "a", ["á"] = "a", ["À"] = "a", ["à"] = "a", ["Ä"] = "a", ["ä"] = "a", ["Â"] = "a", ["â"] = "a",
  ["É"] = "e", ["é"] = "e", ["È"] = "e", ["è"] = "e", ["Ë"] = "e", ["ë"] = "e", ["Ê"] = "e", ["ê"] = "e",
  ["Í"] = "i", ["í"] = "i", ["Ì"] = "i", ["ì"] = "i", ["Ï"] = "i", ["ï"] = "i", ["Î"] = "i", ["î"] = "i",
  ["Ó"] = "o", ["ó"] = "o", ["Ò"] = "o", ["ò"] = "o", ["Ö"] = "o", ["ö"] = "o", ["Ô"] = "o", ["ô"] = "o",
  ["Ú"] = "u", ["ú"] = "u", ["Ù"] = "u", ["ù"] = "u", ["Ü"] = "u", ["ü"] = "u", ["Û"] = "u", ["û"] = "u",
  ["Ñ"] = "n~", ["ñ"] = "n~",
  ["Ç"] = "c", ["ç"] = "c",
  ["¿"] = "", ["¡"] = "", ["«"] = "", ["»"] = "", ["“"] = "", ["”"] = "", ["‘"] = "", ["’"] = "",
}

local function sort_key(str)
  if not str then return "" end
  local s = str
  for k, v in pairs(accent_map) do
    s = s:gsub(k, v)
  end
  s = s:lower()
  -- Quita puntuación inicial para ordenar por la primera letra/dígito real
  s = s:gsub("^[%s%p]+", "")
  s = s:gsub("%s+", " ")
  return s
end

-- ============================================================================
-- 2. REGISTRO DE CANCIONES Y CONSTRUCCIÓN DEL ÍNDICE
-- ============================================================================

function M.reset()
  M.songs = {}
  M.current_category_id = 0
  M.ordered = {}
end

function M.set_category(cat_id)
  M.current_category_id = tonumber(cat_id) or 0
end

function M.register_song(id, title, artist)
  table.insert(M.songs, {
    id = tonumber(id),
    title = title or "",
    artist = artist or "",
    category_id = M.current_category_id,
    title_key = sort_key(title or ""),
    artist_key = sort_key(artist or ""),
  })
end

function M.build_order(mode)
  mode = (mode or "manual"):lower()
  local list = {}
  for i, s in ipairs(M.songs) do
    list[i] = s
  end

  if mode == "alfabetico" or mode == "alfabético" or mode == "titulo" or mode == "título" then
    table.sort(list, function(a, b)
      if a.title_key ~= b.title_key then
        return a.title_key < b.title_key
      end
      return a.id < b.id
    end)
  elseif mode == "artista" then
    table.sort(list, function(a, b)
      local a_empty = (a.artist_key == "")
      local b_empty = (b.artist_key == "")
      if a_empty ~= b_empty then
        return not a_empty -- Canciones sin artista al final
      end
      if a.artist_key ~= b.artist_key then
        return a.artist_key < b.artist_key
      end
      if a.title_key ~= b.title_key then
        return a.title_key < b.title_key
      end
      return a.id < b.id
    end)
  end

  M.ordered = list
  return list
end

function M.emit_index(mode)
  mode = (mode or "manual"):lower()
  M.build_order(mode)

  local last_cat_id = 0
  local last_artist_key = nil

  for display_num, song in ipairs(M.ordered) do
    if mode == "manual" then
      if song.category_id ~= 0 and song.category_id ~= last_cat_id then
        tex.sprint(string.format("\\cancioneroIndiceCategoriaPorId{%d}", song.category_id))
        last_cat_id = song.category_id
      end
      tex.sprint(string.format("\\cancioneroIndiceFila{%d}{%d}{1}", display_num, song.id))
    elseif mode == "artista" then
      local akey = (song.artist_key ~= "") and song.artist_key or "__sin_artista__"
      if akey ~= last_artist_key then
        if song.artist_key ~= "" then
          tex.sprint(string.format("\\cancioneroIndiceCategoriaArtista{%d}", song.id))
        else
          tex.sprint("\\cancioneroIndiceCategoriaTexto{Sin artista}")
        end
        last_artist_key = akey
      end
      -- En modo artista ya está el encabezado del artista, no repetimos artista en cada fila
      tex.sprint(string.format("\\cancioneroIndiceFila{%d}{%d}{0}", display_num, song.id))
    else
      -- Modo alfabético
      tex.sprint(string.format("\\cancioneroIndiceFila{%d}{%d}{1}", display_num, song.id))
    end
  end
end

function M.emit_songs()
  for display_num, song in ipairs(M.ordered) do
    tex.sprint(string.format("\\cancioneroRenderizarCancion{%d}{%d}", display_num, song.id))
  end
end

-- ============================================================================
-- 3. TRANSPOSICIÓN MUSICAL AUTOMÁTICA DE ACORDES
-- ============================================================================

local note_to_semi = {
  C = 0, D = 2, E = 4, F = 5, G = 7, A = 9, B = 11,
}

local sharp_names = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
local flat_names  = { "C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B" }

-- Tonalidades estándar que prefieren bemoles (mayores y relativas menores)
local flat_keys = {
  ["F"] = true, ["Bb"] = true, ["Eb"] = true, ["Ab"] = true, ["Db"] = true, ["Gb"] = true,
  ["Dm"] = true, ["Gm"] = true, ["Cm"] = true, ["Fm"] = true, ["Bbm"] = true, ["Ebm"] = true,
}

local function normalize_accidentals(s)
  if not s then return "" end
  s = s:gsub("\\#", "#")
  s = s:gsub("♯", "#")
  s = s:gsub("♭", "b")
  return s
end

local function parse_note_at(str, pos)
  local letter = str:sub(pos, pos)
  local base = note_to_semi[letter]
  if not base then return nil end
  local next_pos = pos + 1
  local acc = ""
  local c = str:sub(next_pos, next_pos)
  if c == "#" then
    base = (base + 1) % 12
    acc = "#"
    next_pos = next_pos + 1
  elseif c == "b" then
    base = (base - 1) % 12
    acc = "b"
    next_pos = next_pos + 1
  end
  return base, next_pos, letter, acc
end

local function transpose_semi(semi, shift, use_flats)
  local new_semi = (semi + shift) % 12
  if new_semi < 0 then new_semi = new_semi + 12 end
  if use_flats then
    return flat_names[new_semi + 1]
  else
    return sharp_names[new_semi + 1]
  end
end

local function is_start_boundary(str, pos)
  if pos == 1 then return true end
  local prev = str:sub(pos - 1, pos - 1)
  if prev:match("[%s%[%(%|,;:%-%+→]") then
    return true
  end
  -- En-dash (– = E2 80 93) o em-dash (— = E2 80 94) o flecha (→ = E2 86 92)
  if pos >= 4 then
    local prev3 = str:sub(pos - 3, pos - 1)
    if prev3 == "–" or prev3 == "—" or prev3 == "→" or prev3 == "·" then
      return true
    end
  end
  return false
end

local function is_end_boundary(str, pos)
  if pos > #str then return true end
  local ch = str:sub(pos, pos)
  if ch:match("[%s%]%)|,;:%-%./%*]") then
    return true
  end
  local ch3 = str:sub(pos, pos + 2)
  if ch3 == "–" or ch3 == "—" or ch3 == "→" or ch3 == "×" or ch3 == "·" then
    return true
  end
  return false
end

-- Verifica si un grupo entre paréntesis corresponde a extensiones de acorde, ej. (11), (add9), (b5,#9)
local function is_chord_paren_content(inner)
  if not inner or inner == "" then return false end
  local rest = inner:gsub("%s+", "")
  while #rest > 0 do
    local m = rest:match("^maj[0-9]*")
      or rest:match("^min[0-9]*")
      or rest:match("^add[0-9]+")
      or rest:match("^sus[24]?")
      or rest:match("^no[0-9]+")
      or rest:match("^omit[0-9]+")
      or rest:match("^dim[0-9]*")
      or rest:match("^aug[0-9]*")
      or rest:match("^[#b%+%-]?[0-9]+")
      or rest:match("^[,/]")
    if not m or #m == 0 then
      return false
    end
    rest = rest:sub(#m + 1)
  end
  return true
end

-- Intenta leer la cola de un acorde a partir de pos; devuelve (suffix, new_pos)
local function match_chord_suffix(str, pos)
  local start_pos = pos
  local cur = pos
  local len = #str

  while cur <= len do
    local sub = str:sub(cur)
    local matched = nil

    -- Extensiones entre paréntesis: (11), (add9), (b5), etc.
    if sub:sub(1, 1) == "(" then
      local close = sub:find(")", 2, true)
      if close then
        local inner = sub:sub(2, close - 1)
        if is_chord_paren_content(inner) then
          matched = sub:sub(1, close)
        end
      end
    end

    -- Palabras clave de cualidad/extensión
    if not matched then
      matched = sub:match("^maj[0-9]*")
        or sub:match("^min[0-9]*")
        or sub:match("^dim[0-9]*")
        or sub:match("^aug[0-9]*")
        or sub:match("^sus[24]?")
        or sub:match("^add[0-9]+")
        or sub:match("^omit[0-9]+")
        or sub:match("^no[0-9]+")
        or sub:match("^M[0-9]+")
    end

    -- Manejo de 'm' o 'M' sin lookahead PCRE
    if not matched then
      local first = sub:sub(1, 1)
      local second = sub:sub(2, 2)
      if (first == "m" or first == "M") and not second:match("[a-z]") then
        matched = first
      end
    end

    -- Símbolos UTF-8 musicales: °, ø, Δ
    if not matched then
      if sub:sub(1, 2) == "°" or sub:sub(1, 2) == "ø" then
        matched = sub:sub(1, 2)
      elseif sub:sub(1, 3) == "Δ" then
        matched = sub:sub(1, 3)
      end
    end

    -- Alteraciones y números: 7, 9, 11, 13, b5, #9, +5, -5, /5-, /9
    if not matched then
      matched = sub:match("^[#b%+%-][0-9]+")
        or sub:match("^[0-9]+[%+%-]?")
        or sub:match("^/[0-9]+[%+%-]?")
        or sub:match("^%+")
    end

    if matched and #matched > 0 then
      cur = cur + #matched
    else
      break
    end
  end

  return str:sub(start_pos, cur - 1), cur
end

local function decide_use_flats(preferir, text, song_key, shift)
  preferir = (preferir or "auto"):lower()
  if preferir == "bemoles" or preferir == "flats" or preferir == "b" then
    return true
  elseif preferir == "sostenidos" or preferir == "sharps" or preferir == "#" then
    return false
  end

  -- Modo auto:
  -- 1. Si hay tonalidad definida, comprobamos si la tonalidad transpuesta usa bemoles.
  if song_key and song_key ~= "" then
    local k = normalize_accidentals(song_key):gsub("^%s+", ""):gsub("%s+$", "")
    local semi, after = parse_note_at(k, 1)
    if semi then
      local rest = k:sub(after)
      local is_minor = (rest:sub(1, 1) == "m" and rest:sub(1, 3) ~= "maj")
      local cand_flat = transpose_semi(semi, shift, true) .. (is_minor and "m" or "")
      if flat_keys[cand_flat] then
        return true
      end
      return false
    end
  end

  -- 2. Sin tonalidad explícita: si el texto original tiene bemoles y no sostenidos, preferimos bemoles.
  local has_sharp = text:find("#", 1, true) ~= nil
  local has_flat = text:match("[A-G]b") ~= nil
  if has_flat and not has_sharp then
    return true
  end

  -- 3. Por defecto sostenidos (convención habitual en guitarristas / cancioneros en español)
  return false
end

function M.transpose_key(key_str, semitones, preferir)
  local shift = tonumber(semitones) or 0
  local k = normalize_accidentals(key_str or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if k == "" or shift == 0 then
    return k
  end
  local semi, after = parse_note_at(k, 1)
  if not semi then
    return k
  end
  local rest = k:sub(after)
  local use_flats = decide_use_flats(preferir, k, k, shift)
  return transpose_semi(semi, shift, use_flats) .. rest
end

function M.transpose_chords(text, semitones, preferir, song_key)
  local clean = normalize_accidentals(text or "")
  local shift = tonumber(semitones) or 0
  if shift == 0 or clean == "" then
    return clean
  end

  local use_flats = decide_use_flats(preferir, clean, song_key, shift)
  local out = {}
  local i = 1
  local len = #clean

  while i <= len do
    local matched_chord = false

    if is_start_boundary(clean, i) then
      local root_semi, after_root = parse_note_at(clean, i)
      if root_semi then
        local suffix, after_suffix = match_chord_suffix(clean, after_root)
        local final_pos = after_suffix
        local bass_semi = nil

        -- Bajo opcional en acordes con barra (ej. Em7/B, D/F#)
        if clean:sub(after_suffix, after_suffix) == "/" then
          local b_semi, after_bass = parse_note_at(clean, after_suffix + 1)
          if b_semi and is_end_boundary(clean, after_bass) then
            bass_semi = b_semi
            final_pos = after_bass
          end
        end

        if is_end_boundary(clean, final_pos) then
          local new_root = transpose_semi(root_semi, shift, use_flats)
          if bass_semi then
            local new_bass = transpose_semi(bass_semi, shift, use_flats)
            table.insert(out, new_root .. suffix .. "/" .. new_bass)
          else
            table.insert(out, new_root .. suffix)
          end
          i = final_pos
          matched_chord = true
        end
      end
    end

    if not matched_chord then
      table.insert(out, clean:sub(i, i))
      i = i + 1
    end
  end

  return table.concat(out)
end

function M.print_transposed_chords(text, semitones, preferir, song_key)
  local result = M.transpose_chords(text, semitones, preferir, song_key)
  -- Catcode table -2: imprime caracteres literales (#, %, &, etc. sin errores de TeX)
  tex.sprint(-2, result)
end

function M.print_transposed_key(key_str, semitones, preferir)
  local result = M.transpose_key(key_str, semitones, preferir)
  tex.sprint(-2, result)
end

-- ============================================================================
-- 4. UTILIDAD PARA LÍNEAS DE TABLATURA (preserva espacios exactos)
-- ============================================================================

function M.print_tab_line(text)
  local s = (text or ""):gsub(" ", "\194\160") -- espacio de no separación U+00A0
  tex.sprint(-2, s)
end

return M
