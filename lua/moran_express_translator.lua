-- Moran Translator (for Express Editor)
-- Copyright (c) 2023--2027 ksqsf
--
-- Ver: 0.13.0
--
-- This file is part of Project Moran
-- Licensed under GPLv3
--
-- 0.13.0: 重構。
--
-- 0.12.4: 修復前導分隔符未被剝離的問題。
--
-- 0.12.3: 增加 `f 標記表示「重排但無提示符」，以解決此前
-- quick_code_indicator_skip_chars = true 時單字不被重排的問題。
--
-- 0.12.2: 增加 disable_sentence_candidates_upto 設置，用於在特定碼數
-- 前禁止整句輸出。
--
-- 0.12.1: 造詞模式阻止輸出簡碼碼表多字詞
--
-- 0.12.0: 引入惰性加載
--
-- 0.11.0: 引入 quick_code_in_sentence_making 配置項。
-- 該配置項改進了魔然最初的一項設計（造詞時禁止輸出固定選項）以維持造詞能力，
-- 但事實上配合 reorder_filter 可以取消這一限制。
-- (輔篩模式此前的 fix/use_dict 已經實現該功能。)
--
-- 0.10.1: 配合主方案變更的次要修改。
--
-- 0.10.0: 增加 inject_prioritize 支持。
--
-- 0.9.0: show_words_anyway 和 show_chars_anyway 分別更名爲
-- inject_fixed_words 和 inject_fixed_chars。爲保持兼容性，原名還可以
-- 繼續使用（優先級高於新名），但未來可能被刪除。
--
-- 0.8.1: 支持 word_filter_match_indicator。
--
-- 0.8.0: 適配 hint_filter，支持詞輔提前提示。
--
-- 0.7.2: 修正詞輔在三字詞可能不生效的問題。
--
-- 0.7.1: 修正詞輔與整句輔的一處兼容性問題，並優化了性能。
--
-- 0.7.0: 定義 show_words_anyway、show_chars_anyway 和固詞模式同時開啓
-- 時的語義。
--
-- 0.6.1, 0.6.2: show_words_anyway 在四碼時跳過二字詞。
--
-- 0.6.0: 增加 show_chars_anyway 和 show_words_anyway 設置，允許將
-- fixed 碼表的單字全碼放置在第二位，不再需要打全碼。如輸入「jwrg」就
-- 可以在第二位得到「佳」，按分號選取之。
--
-- 0.5.2: 修復與 quick_code_hint 的兼容性問題。
--
-- 0.5.1: 修復「出簡讓全」的性能問題。
--
-- 0.5.0: 修復詞庫維護問題。使用簡碼鍵入的字的字頻，不會被增加到
-- script translator 的用戶詞庫中，導致長時間使用後，生僻字的字頻反而
-- 更高，構詞和整句會被干擾。
--
-- 在方案中引用時，需增加 @with_reorder 標記，並把
-- moran_reorder_filter 添加爲第一個 filter。
--
-- 0.4.2: 修復內存泄露。
--
-- 0.4.0: 增加詞輔功能。
--
-- 0.3.2: 允許用戶自定義出簡讓全的各項設置：是否啓用、延遲幾位候選、是
-- 否顯示簡快碼提示。
--
-- 0.3.1: 允許自定義簡快碼提示符。
--
-- 0.3.0: 增加單字輸出的出簡讓全。
--
-- 0.2.0: 增加固定二字詞模式。
--
-- 0.1.0: 本翻譯器用於解決 Rime 原生的翻譯流程中，多翻譯器會互相干擾、
-- 導致造詞機能受損的問題。以「驚了」造詞爲例：用戶輸入 jym le，選擇第
-- 一個字「驚」後，再選「了」字，這時候將無法造出「驚了」這個詞。這是
-- 因爲「了」是從碼表翻譯器輸出的，在 script 翻譯器的視角看來，並不知
-- 道用戶輸出了「驚了」兩個字，所以造不出詞。
--
-- 目前版本的解決方法是：用戶選過字後，臨時禁用 table 翻譯器，使得
-- script 可以看到所有輸入，從而解決造詞問題。

local moran = require("moran")
local top = {}

local kAny = 0
local kChar = 1
local kWord = 2

function top.init(env)
    -- 簡快碼相關配置項
    env.quick_code_indicator = env.engine.schema.config:get_string("moran/quick_code_indicator") or "⚡️"
    env.quick_code_in_sentence_making = moran.get_config_bool(env, "moran/quick_code_in_sentence_making", true)
    if env.name_space == 'with_reorder' then
        -- `F 表示碼表輸出，會被 reorder_filter 重排
        env.quick_code_indicator = '`F'
    else
        -- 若不啓用 reorder_filter，則不允許造句時產生碼表輸出
        env.quick_code_in_sentence_making = false
    end
    env.char_indicator = env.quick_code_indicator
    if moran.get_config_bool(env, "moran/quick_code_indicator_skip_chars", false) then
        -- `f 和 `F 都參與重排；`f 不顯示簡碼提示符。
        env.char_indicator = env.name_space == "with_reorder" and "`f" or nil
    end

    -- 出簡讓全相關配置項
    env.ijrq_enable = env.engine.schema.config:get_bool("moran/ijrq/enable")
    env.ijrq_defer = env.engine.schema.config:get_int("moran/ijrq/defer") or env.engine.schema.config:get_int("menu/page_size") or 5
    env.ijrq_hint = env.engine.schema.config:get_bool("moran/ijrq/show_hint")
    env.ijrq_suffix = env.engine.schema.config:get_string("moran/ijrq/suffix") or 'o'
    env.enable_word_filter = env.engine.schema.config:get_bool("moran/enable_word_filter")
    env.word_filter_match_indicator = env.engine.schema.config:get_string("moran/word_filter_match_indicator")
    env.enable_aux_hint = env.engine.schema.config:get_bool("moran/enable_aux_hint")
    env.inject_fixed_chars = env.engine.schema.config:get_bool("moran/show_chars_anyway") or env.engine.schema.config:get_bool("moran/inject_fixed_chars")
    env.inject_fixed_words = env.engine.schema.config:get_bool("moran/show_words_anyway") or env.engine.schema.config:get_bool("moran/inject_fixed_words")

    local inject_prioritize = env.engine.schema.config:get_string("moran/inject_prioritize")
    if inject_prioritize == 'word' then
        env.inject_prioritize = kWord
    elseif inject_prioritize == 'char' then
        env.inject_prioritize = kChar
    else
        env.inject_prioritize = kAny
    end

    -- quick_code_hint 開啓時出簡讓全不應該輸出 comment，簡碼會由 quick_code_hint 輸出。
    env.enable_quick_code_hint = env.engine.schema.config:get_bool("moran/enable_quick_code_hint") or false

    -- disable_sentence_candidates_upto
    env.disable_sentence_candidates_upto = env.engine.schema.config:get_int("moran/disable_sentence_candidates_upto") or 0

    -- Rime 組件
    env.fixed = Component.Translator(env.engine, "", "table_translator@fixed")
    if Component.ScriptTranslator then
        env.smart = Component.ScriptTranslator(env.engine, "", "script_translator@smart")
        env.smart.spelling_hints = env.enable_word_filter and 3 or 0
        env.bypass_smart_transform = not env.enable_word_filter
    else
        -- 兼容舊版 librime-lua
        env.smart = Component.Translator(env.engine, "", "script_translator@smart")
        env.bypass_smart_transform = false
    end
    env.rfixed = moran.Thunk(function()
            return ReverseLookup(env.engine.schema.config:get_string("fixed/dictionary") or "moran_fixed")
    end)

    -- output 狀態
    env.output_i = 0
    env.output_injected_secondary = {}
    env.output_seg = nil

    -- 其他配置
    local delim = (env.engine.schema.config:get_string("speller/delimiter") or " '")
    env.leading_delimiters = "^[" .. delim:gsub("(%W)", "%%%1") .. "]+"
end

function top.fini(env)
    env.fixed = nil
    env.smart = nil
    env.rfixed = nil
    env.output_injected_secondary = nil
    collectgarbage()
end

local function mark_fixed(env, cand, is_char)
    if not is_char then
        cand.comment = env.quick_code_indicator
    elseif env.char_indicator then
        cand.comment = env.char_indicator
    end
end

local function strip_leading_delimiters(env, input)
    return (input:gsub(env.leading_delimiters, ""))
end

-- 碼表按 segment.start + input.length 計算候選終點。
-- smart 則使用原始輸入，以保留正確的音節圖。
local function fixed_query_args(env, input, seg)
    local code = strip_leading_delimiters(env, input)
    if #code == #input then
        return code, seg
    end
    local fixed_seg = Segment(seg._start + #input - #code, seg._end)
    fixed_seg.tags = seg.tags
    return code, fixed_seg
end

local function output_fixed(env, code, seg, input_len, is_sentence_making)
    if is_sentence_making and not env.quick_code_in_sentence_making then
        return
    end
    local fixed_res = env.fixed:query(code, seg)
    if fixed_res == nil then
        return
    end
    if input_len == 4 and not env.engine.context:get_option("inflexible") then
        return
    end
    if input_len > 4 and is_sentence_making then
        return
    end

    for cand in fixed_res:iter() do
        local len = utf8.len(cand.text)
        if input_len == 4 then
            -- 固詞模式默認只輸出二字詞，按配置加入單字及長詞。
            if len == 2 or (len == 1 and env.inject_fixed_chars)
                or (len > 2 and env.inject_fixed_words) then
                top.output_from_fixed(env, cand, is_sentence_making)
            end
        elseif not is_sentence_making or len == 1 then
            top.output_from_fixed(env, cand, is_sentence_making)
        end
    end
end

-- | 動詞模式下，將指定的碼表候選注入首選之後。
local function prepare_injections(env, fixed_input, fixed_seg, is_sentence_making)
    local deferred = {}
    local priority = env.inject_prioritize
    for cand in moran.query_translation(env.fixed, fixed_input, fixed_seg, nil) do
        local len = utf8.len(cand.text)
        if (env.inject_fixed_chars and len == 1) or
            (env.inject_fixed_words and len > 2 and not is_sentence_making) then
            local kind = len == 1 and kChar or kWord
            mark_fixed(env, cand:get_genuine(), len == 1)
            if priority == kAny or priority == kind then
                table.insert(env.output_injected_secondary, cand)
            else
                table.insert(deferred, cand)
            end
        end
    end
    for _, cand in ipairs(deferred) do
        table.insert(env.output_injected_secondary, cand)
    end
end

-- | 輸出詞輔候選。
local function output_word_filter(env, raw_input, seg, input_len)
    -- 詞輔在正常輸出之前，以提高其優先級
    if env.enable_word_filter and (input_len == 5 or input_len == 7) then
        local real_input = raw_input:sub(1, -2)
        local user_ac = raw_input:sub(-1)
        local iter = top.raw_query_smart(env, real_input, seg, true)
        for cand in iter do
            local preedit = strip_leading_delimiters(env, cand.preedit)
            local len_match = (input_len == 7 and #preedit == 8) or (input_len == 5 and #preedit == 5)
            local idx = len_match and cand.comment:find(user_ac)
            local only_sp = (preedit:sub(3,3) == ' ') and (#preedit < 6 or preedit:sub(6,6) == ' ')
            if only_sp and idx then
                cand._end = cand._end + 1
                cand.preedit = raw_input
                if env.word_filter_match_indicator then
                    cand.comment = env.word_filter_match_indicator
                end
                top.output(env, cand)
            end
            if #preedit <= 2 then
                break
            end
        end
    end
end

-- | 輸出整句候選。
local function output_smart(env, raw_input, seg, fixed_input, input_len)
    -- smart 在 fixed 之後輸出。
    -- 當需要詞輔時，保留 comment，以「提前」（用戶輸入詞輔前）提示輔助碼。
    local smart_iter = top.raw_query_smart(env, raw_input, seg, env.enable_word_filter and env.enable_aux_hint)
    local ijrq_enabled = env.ijrq_enable
        and ((input_len == 4) or (input_len == 5 and fixed_input:sub(5,5) == env.ijrq_suffix))
    if not ijrq_enabled then
        -- 不啓用出簡讓全時
        for cand in smart_iter do
            top.output(env, cand)
        end
    else
        -- 啓用出簡讓全時
        local immediate_set = {}
        local deferred_set = {}
        for cand in smart_iter do
            local cand_len = utf8.len(cand.text)
            local defer = false
            -- 如果輸出有詞，說明在拼詞，用戶很可能要使用高頻字，故此時停止出簡讓全。
            if (ijrq_enabled and cand_len > 1) then
                ijrq_enabled = false
            end
            if (ijrq_enabled and cand_len == 1) then
                local fixed_codes = env.rfixed():lookup(cand.text)
                for code in fixed_codes:gmatch("%S+") do
                    if #code < 4
                        and string.sub(fixed_input, 1, #code) == code
                    then
                        defer = true
                        if env.ijrq_hint and not env.enable_quick_code_hint
                            and strip_leading_delimiters(env, cand.preedit):sub(1, 4) == fixed_input:sub(1, 4) then
                            cand.comment = code
                        end
                        break
                    end
                end
            end
            if (not defer) then
                table.insert(immediate_set, cand)
            else
                table.insert(deferred_set, cand)
            end
            if not ijrq_enabled and #immediate_set >= env.ijrq_defer then
                break
            end
        end
        for i = 1, math.min(env.ijrq_defer, #immediate_set) do
            top.output(env, immediate_set[i])
        end
        for i = 1, #deferred_set do
            top.output(env, deferred_set[i])
        end
        for i = math.min(env.ijrq_defer, #immediate_set) + 1, #immediate_set do
            top.output(env, immediate_set[i])
        end
        if not ijrq_enabled then
            for cand in smart_iter do
                top.output(env, cand)
            end
        end
    end
end

function top.func(raw_input, seg, env)
    top.output_begin(env, seg)

    -- 每 10% 的翻譯觸發一次 GC
    if math.random() < 0.1 then
        collectgarbage()
    end

    -- 不帶前導分隔符的輸入，給 fixed 用
    local fixed_input, fixed_seg = fixed_query_args(env, raw_input, seg)
    -- 大部分邏輯判斷應該忽略前導分隔符
    local input_len = utf8.len(fixed_input)

    local is_sentence_making = env.engine.context.input ~= raw_input
    local suppress_smart = env.disable_sentence_candidates_upto >= input_len

    output_fixed(env, fixed_input, fixed_seg, input_len, is_sentence_making)
    if env.output_i == 0 and input_len == 4 then
        prepare_injections(env, fixed_input, fixed_seg, is_sentence_making)
    end
    if not suppress_smart then
        output_word_filter(env, raw_input, seg, input_len)
        output_smart(env, raw_input, seg, fixed_input, input_len)
    end

    -- 若前面都沒有輸出候選，放寬碼表候選的限制。
    if env.output_i == 0 then
        for cand in moran.query_translation(env.fixed, fixed_input, fixed_seg, nil) do
            local is_char = utf8.len(cand.text) == 1
            if not is_sentence_making or is_char then
                mark_fixed(env, cand, is_char)
                top.output(env, cand)
            end
        end
    end
end

-- | 每次 translation 開始前應該初始化 output 狀態
function top.output_begin(env, seg)
    env.output_i = 0
    env.output_injected_secondary = {}
    env.output_seg = seg
end

-- | 支持候選注入的 yield
function top.output(env, cand)
    -- 注意：需要保證 spelling hint 僅對 3 字以下詞開啓
    cand._start = env.output_seg._start                  -- 消耗前導分隔符
    cand._end = math.min(env.output_seg._end, cand._end) -- 保證後續未翻譯的輸入不被誤吞
    yield(cand)
    env.output_i = env.output_i + 1
    if env.output_i == 1 then
        -- drain injected cands
        local cands = env.output_injected_secondary
        env.output_injected_secondary = {}
        for _, c in ipairs(cands) do
            top.output(env, c)
        end
    end
end

function top.output_from_fixed(env, cand, is_sentence_making)
    local len = utf8.len(cand.text)
    if not is_sentence_making or len == 1 or len == 2 then
        mark_fixed(env, cand, len == 1)
        top.output(env, cand)
    end
end

-- | Query the smart translator for input, and transform the comment
-- | for candidates whose length is 2 or 3 characters long.
function top.raw_query_smart(env, input, seg, with_comment)
    if env.bypass_smart_transform then
        return moran.query_translation(env.smart, input, seg, nil)
    end
    local transform = function(cand)
        local cand_len = utf8.len(cand.text)
        if cand_len == 2 or cand_len == 3 then
            if with_comment then
                cand:get_genuine().comment = cand.comment:gsub("[a-z]+;([a-z])[a-z] ?", "%1")
            else
                cand:get_genuine().comment = ""
            end
        else
            cand:get_genuine().comment = ""
        end
        return cand
    end
    return moran.query_translation(env.smart, input, seg, transform)
end

return top

-- Local Variables:
-- lua-indent-level: 4
-- End:
