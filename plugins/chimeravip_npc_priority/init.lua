-- ChimeraVIP NPC priority: independent optional plugin, no upstream patch.
return {
    name="chimeravip_npc_priority",
    deps={"npcs"},
    setup=function(ctx)
        local npcs=ctx:use("npcs")
        local token={}
        _G.chimera_vip_npc_priority=token
        -- A declared dependency installs this trigger AFTER the official
        -- NPC trigger, also on dependency reload. Read the rendered line,
        -- not the original regex match; no per-line timer or reprinting.
        ctx:trigger("^",function()
            if _G.chimera_vip_npc_priority~=token then return end
            local vip=rawget(_G,"chimera_vip")
            local b=vip and vip.bestiary
            if not b or not b.active or not b.data.enabled or not b.data.priority then return end
            local text=type(getCurrentLine)=="function" and getCurrentLine() or line
            if type(text)=="string" then b:highlight(text,npcs.find) end
        end)
        ctx:cleanup(function()
            if _G.chimera_vip_npc_priority==token then _G.chimera_vip_npc_priority=nil end
        end)
        return {}
    end,
}
