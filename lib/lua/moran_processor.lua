-- moran_processor.lua
-- Synopsis: 適用於魔然方案默認模式的按鍵處理器
-- Author: ksqsf
-- License: MIT license
-- Version: 0.6.2

-- 主要功能：
-- 1. 選擇第二個首選項，但可用於跳過 emoji 濾鏡產生的候選
-- 2. 快速切換強制切分
-- 3. 快速取出/放回被吞掉的輔助碼
-- 4. shorthand 略碼
-- 4. Ctrl-S 在兩個字集間快速切換

-- ChangeLog:
--  0.6.2: 快速重複上屏不再依賴 auto_select
--  0.6.1: 優化 Ctrl-S 在無 reset 時的行爲
--  0.6.0: 增加 Ctrl-S
--  0.5.1: 優化快捷鍵 consume 邏輯
--  0.5.0: 重構強制切分，增加 4單字-2 => 3-3 規則
--  0.4.4: 允許 Ctrl+L 拆開四碼
--  0.4.3: 修復 Ctrl+L 的單字判別條件
--  0.4.2: 放鬆取出輔助碼的條件，Ctrl+O 用於取出輔助碼
--  0.4.1: Ctrl+L 增加對 yyxxo 的支持
--  0.4.0: 增加固定格式略碼功能
--  0.3.0: 增加取出/放回被吞掉的輔助碼的能力
--  0.2.0: 增加快速切換切分的能力，因而從 moran_semicolon_processor 更名爲 moran_processor
--  0.1.5: 修復獲取 candidate_count 的邏輯
--  0.1.4: 數字也增加到條件裏

local moran = require("moran")

local kRejected = 0
local kAccepted = 1
local kNoop = 2
local kConsumingNoop = 3  -- 只要有候選窗，就不應該把快捷鍵傳遞給下層程序

local function semicolon_processor(key_event, env)
    if key_event.keycode ~= 0x3B then
        return kNoop
    end

    local context = env.engine.context
    local composition = context.composition
    if composition:empty() then
        return kNoop
    end

    local segment = composition:back()
    local menu = segment.menu
    local page_size = env.engine.schema.page_size

    -- Special cases: for 'ovy' and 快符, just send ';'
    if context.input:find('^ovy') or context.input:find('^;') then
        return kNoop
    end

    -- Special case: if there is only one candidate, just select it!
    local candidate_count = menu:prepare(page_size)
    if candidate_count == 1 then
        context:select(0)
        return kAccepted
    end

    -- If it is not the first page, simply send 2.
    local selected_index = segment.selected_index
    if selected_index >= page_size then
        local page_num = math.floor(selected_index / page_size)
        context:select(page_num * page_size + 1)
        return kAccepted
    end

    -- First page: do something more sophisticated.
    local i = 1
    while i < page_size do
        local cand = menu:get_candidate_at(i)
        if cand == nil then
            break
        end
        local cand_text = cand.text
        local codepoint = utf8.codepoint(cand_text, 1)
        if moran.unicode_code_point_is_chinese(codepoint) -- 漢字
            or (codepoint >= 97 and codepoint <= 122)      -- a-z
            or (codepoint >= 65 and codepoint <= 90)       -- A-Z
            or (codepoint >= 48 and codepoint <= 57 and cand.type ~= "simplified") -- 0-9
        then
            context:select(i)
            return kAccepted
        end
        i = i + 1
    end

    -- No good candidates found. Just select the second candidate.
    context:select(1)
    return kAccepted
end

--| 使用快捷鍵從前一段「偷」出輔助碼。
--
-- 例如，想輸入「沒法動」，鍵入 mz'fa'dsl，但輸出是「沒發動」。
-- 此時若選了「沒法」二字，d 會被吞掉。按下該處理器的快捷鍵，可以把 d 再次偷出來。
local function steal_auxcode_processor(key_event, env)
    -- ctrl+l, ctrl+o
    if not (key_event:ctrl() and (key_event.keycode == 0x6c or key_event.keycode == 0x6f)) then
        return kNoop
    end

    local ctx = env.engine.context
    local composition = ctx.composition
    local segmentation = composition:toSegmentation()
    local segs = segmentation:get_segments()
    local n = #segs
    if n == 0 then
        return kNoop
    elseif n == 1 then
        return kConsumingNoop
    end

    -- n >= 2
    local stealer = segs[n]
    local stealee = segs[n-1]
    if stealee:has_tag("_moran_stealee") then
        ctx.input = ctx.input:sub(1, stealer._start) .. ctx.input:sub(stealer._start + 2)
        stealee.tags = stealee.tags - Set({"_moran_stealee"})
        return kAccepted
    end
    if not (stealee.status == 'kSelected' or stealee.status == 'kConfirmed') then
        return kConsumingNoop
    end
    local stealee_cand = stealee:get_selected_candidate()
    local auxcode = stealee_cand.preedit:match("[a-z][a-z][a-z]?([a-z])$")
    if not auxcode then
        return kConsumingNoop
    end
    ctx.input = ctx.input:sub(1, stealer._start) .. auxcode .. ctx.input:sub(stealer._start + 1)
    stealee.tags = stealee.tags + Set({"_moran_stealee"})
    return kAccepted
end

local SEGMENTATION_PATTERNS = {
    [4] = {
        {"^[a-z][a-z]'[a-z][a-z]$", {4}},   -- 2-2   => 4
        {"^[a-z][a-z][a-z][a-z]$", {2, 2}}, -- 4單字 => 2-2
    },
    [5] = {
        {"^[a-z][a-z][ '][a-z][a-z][a-z]$", {3, 2}},  -- 2-3 => 3-2
        {"^[a-z][a-z][a-z][ '][a-z][a-z]$", {2, 3}},  -- 3-2 => 2-3
        {"^[a-z][a-z][a-z][a-z]o$", {2, 3}},          -- 5單字 => 2-3
    },
    [6] = {
        {"^[a-z][a-z][ '][a-z][a-z][ '][a-z][a-z]$", {3, 3}},  -- 2-2-2   => 3-3
        {"^[a-z][a-z][a-z][ '][a-z][a-z][a-z]$", {2, 2, 2}},   -- 3-3     => 2-2-2
        {"^[a-z][a-z][a-z][a-z][ '][a-z][a-z]$", {3, 3}},      -- 4單字-2 => 3-3
        {"^[a-z][a-z][ '][a-z][a-z][a-z][a-z]$", {3, 3}},      -- 4單字-2 => 3-3
    },
    [7] = {
        {"^[a-z][a-z][ '][a-z][a-z][ '][a-z][a-z][a-z]", {2, 3, 2}}, -- 2-2-3 => 2-3-2
        {"^[a-z][a-z][ '][a-z][a-z][a-z][ '][a-z][a-z]", {3, 2, 2}}, -- 2-3-2 => 3-2-2
        {"^[a-z][a-z][a-z][ '][a-z][a-z][ '][a-z][a-z]", {2, 2, 3}}, -- 3-2-2 => 2-2-3
    },
}

local function force_segmentation_processor(key_event, env)
    if not (key_event:ctrl() and key_event.keycode == 0x6c) then  -- ctrl+l
        return kNoop
    end

    local composition = env.engine.context.composition
    if composition:empty() then
        return kNoop
    end

    local seg = composition:back()
    local cand = seg:get_selected_candidate()
    local preedit = ""
    if cand ~= nil then
        preedit = cand.preedit
    end

    local ctx = env.engine.context
    local input = ctx.input:sub(seg._start + 1, seg._end)
    local raw = input:gsub("'", "")  -- 不帶 ' 分隔符的輸入
    local patterns = SEGMENTATION_PATTERNS[#raw]

    if patterns == nil then
        return kConsumingNoop
    end
    local subst = nil
    for _, pattern in ipairs(patterns) do
        local re = pattern[1]
        if input:match(re) ~= nil or preedit:match(re) ~= nil then
            subst = pattern[2]
            break
        end
    end
    if subst == nil then
        return kConsumingNoop
    end

    local head = ctx.input:sub(1, seg._start)
    local body = ""
    local tail = ctx.input:sub(seg._end + 1, -1)
    local i = 1
    for _, seglen in ipairs(subst) do
        local seg = raw:sub(i, i + seglen - 1)
        if i == 1 then
            body = body .. seg
        else
            body = body .. "'" .. seg
        end
        i = i + seglen
    end
    ctx.input = head .. body .. tail

    return kAccepted
end

local shorthands = {
    [string.byte("B")] = function(env, s)
        return s .. "不" .. s
    end,
    [string.byte("L")] = function(env, s)
        return s .. "了" .. s
    end,
    [string.byte("Y")] = function(env, s)
        return s .. "一" .. s
    end,
    [string.byte("V")] = function(env, s)
        if env.engine.context:get_option("std_t2tw") or env.engine.context:get_option("std_s2tw") then
            return s .. "著" .. s .. "著"
        else
            return s .. "着" .. s .. "着"
        end
    end,
    [string.byte("Q")] = function(env, s)
        if env.engine.context:get_option("std_s") or env.engine.context:get_option("std_t2s") then
            return s .. "来" .. s .. "去"
        else
            return s .. "來" .. s .. "去"
        end
    end,
}

local function shorthand_processor(key_event, env)
    local shf = shorthands[key_event.keycode]
    if not key_event:shift() or shf == nil then
        return kNoop
    end

    local composition = env.engine.context.composition
    if composition:empty() then
        return kNoop
    end

    local segment = composition:back()
    local cand = segment:get_selected_candidate()
    local text = cand.text
    env.engine:commit_text(shf(env, text))
    env.engine.context:clear()
    return kAccepted
end

local function variant_toggle_processor(key_event, env)
    if not (key_event:ctrl() and key_event.keycode == 0x73) then
        return kNoop
    end
    local ctx = env.engine.context
    if ctx.composition:empty() then  -- 無候選窗時不響應 Ctrl-S
        return kNoop
    end

    local v1 = env.variants[1]
    local v2 = env.variants[2]
    if ctx:get_option(v1) then
        ctx:set_option(v1, false)
        ctx:set_option(v2, true)
    elseif ctx:get_option(v2) then
        ctx:set_option(v2, false)
        ctx:set_option(v1, true)
    elseif moran.all(
        env.variants,
        function(v) return ctx:get_option(v) == false end
    ) then
        -- 所有選項都爲 false，這意味着用戶未設 reset，亦未手動選擇 option。
        -- 默認安裝中，首選項是 zh_t 或 zh_s（無 opencc），故選擇第二選項。
        ctx:set_option(v2, true)
        ctx:set_option(v1, false)
    elseif not ctx:get_option(v1) and not ctx:get_option(v2) then
        -- 其他用字標準被激活時，切換到第一個
        for _, v in ipairs(env.variants) do
            ctx:set_option(v, false)
        end
        ctx:set_option(v1, true)
    end

    return kAccepted
end

-- 快速重複上屏：輸入 quick_repeat/input 指定的按鍵序列後，直接上屏最近一次提交的內容。
-- 不依賴 speller.auto_select，避免 `;` 產生符號候選時選單不唯一而無法自動上屏。
local function quick_repeat_processor(key_event, env)
    local input = env.quick_repeat_input
    if key_event.keycode ~= input:byte(-1)
        or key_event:ctrl() or key_event:alt() or key_event:shift() or key_event:super()
    then
        return kNoop
    end
    local context = env.engine.context
    if context.input ~= input:sub(1, -2) then
        return kNoop
    end
    local history = context.commit_history
    if history == nil then
        return kNoop
    end
    local text
    for _, record in history:iter() do
        if record.type ~= "thru" then
            text = record.text
            break
        end
    end
    if not text or text == "" then
        return kNoop
    end
    env.engine:commit_text(text)
    context:clear()
    return kAccepted
end

return {
    init = function(env)
        local cfg = env.engine.schema.config
        env.processors = {
            semicolon_processor,
            force_segmentation_processor,
            steal_auxcode_processor,
            variant_toggle_processor,
        }

        local repeat_input = cfg:get_string("quick_repeat/input")
        if repeat_input and repeat_input ~= "" then
            env.quick_repeat_input = repeat_input
            table.insert(env.processors, 1, quick_repeat_processor)
        end

        if cfg:get_bool("moran/shorthands") then
            table.insert(env.processors, shorthand_processor)
        end

        -- 用戶啓用的字集
        local switches = cfg:get_list("switches")
        if switches then
            for i = 0, switches.size - 1 do
                local switch = switches:get_at(i)
                local switch_map = switch and switch:get_map()
                local options = switch_map and switch_map:get("options")
                local variants = options and options:get_list()
                if variants
                    and variants.size >= 2
                    and variants:get_at(0).type == "kScalar"
                    and variants:get_at(0):get_value():get_string():match("^std_")
                    and variants:get_at(1).type == "kScalar"
                    and variants:get_at(1):get_value():get_string():match("^std_")
                then
                    env.variants = {}
                    for j = 0, variants.size - 1 do
                        local variant = variants:get_at(j)
                        if variant and variant.type == "kScalar" then
                            table.insert(env.variants, variant:get_value():get_string())
                        end
                    end
                    break
                end
            end
        end
        if not env.variants then
            log.error('moran_processor: switches 中未找到字形變體列表, 如 "std_t2s"! 回落至默認值 [std_t, std_t2s]')
            env.variants = { "std_t", "std_t2s" }
        end
        -- print('v1 = ' .. env.variants[1])
        -- print('v2 = ' .. env.variants[2])
    end,

    fini = function(env)
    end,

    func = function(key_event, env)
        if key_event:release() then
            return kNoop
        end

        local should_consume = false
        for _, processor in pairs(env.processors) do
            local res = processor(key_event, env)
            if res == kAccepted or res == kRejected then
                return res
            elseif res == kConsumingNoop then
                should_consume = true
            end
        end
        if key_event:ctrl() and should_consume then
            return kAccepted
        end

        return kNoop
    end
}

-- Local Variables:
-- lua-indent-level: 4
-- End:
