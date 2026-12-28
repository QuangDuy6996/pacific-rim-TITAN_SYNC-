--!strict
-- Live side of trading: who is asking whom, both offers, and recovery after a crash.
-- T.enabled stays false until DATA_RECOVERY.md is signed off. Recovery runs either way.
return function(T: any, P: any, users: { [number]: any }, tell: (any, string) -> (), spawn: any)
    local D: any = { T = T }
    local function free(u: any): boolean
        return u ~= nil and u.player ~= nil and u.loaded and not u.readonly and u.index == 0
            and not u.ready and not u.deal and not u.trading
    end
    local function other(u: any): any
        local s = u.deal
        return s and s.users[if s.users[1] == u then 2 else 1]
    end
    local function stop(u: any, why: string)
        local s = u.deal
        if not s or s.phase == "Working" then
            return
        end
        for _, x in ipairs(s.users :: { any }) do
            x.deal, x.asked = nil, nil
            tell(x, why)
        end
    end
    local function exchange(s: any)
        local a, b = s.users[1], s.users[2]
        a.trading, b.trading = true, true
        local ok, result = pcall(T.run, P.vault, "trade:" .. P.guid(), P.side(a), P.side(b), s.offer[1], s.offer[2], os.time())
        for _, x in ipairs(s.users :: { any }) do
            x.deal, x.asked, x.trading = nil, nil, nil
            tell(x, if ok and result == "Commit" then "Đã đổi xong"
                elseif ok and result == "Abort" then "Không đổi được, hai món giữ nguyên"
                else "Đang đối soát, món tạm khóa")
        end
    end
    -- Finishes trades cut short by a crash. Called when a record opens and on every lease renewal.
    function D.recover(u: any)
        if u.trading or u.readonly or not u.loaded or not next(u.p.trades) then
            return
        end
        u.trading = true
        pcall(T.recover, P.vault, P.side(u), u.p.trades)
        u.trading = nil
    end
    function D.command(u: any, k: string, v: number, now: number): boolean
        if string.sub(k, 1, 5) ~= "Trade" then
            return false
        end
        local s = u.deal
        if k == "TradeStop" then
            u.asked = nil
            stop(u, "Đã hủy trao đổi")
        elseif not T.enabled then
            tell(u, "Trao đổi đang tắt")
        elseif k == "TradeAsk" then
            local x = users[v]
            if x == u or not free(u) or not free(x) then
                tell(u, "Chưa thể trao đổi")
            elseif x.asked == u.id then
                local new = T.session(now)
                new.users = { x, u }
                u.deal, x.deal = new, new
            else
                u.asked = x.id
                tell(x, u.player.DisplayName .. " muốn trao đổi")
            end
        elseif s then
            local side = if s.users[1] == u then 1 else 2
            if k == "TradePick" then
                local item = if v == 1 then u.p.items[u.idx] else nil
                local why = item and T.blocked(u.p, item.uid, item.version, os.time())
                tell(u, why or T.offer(s, side, item, now))
            elseif k == "TradeOk" then
                local why = T.confirm(s, side, v, now)
                if why == "Go" then
                    spawn(exchange, s)
                else
                    tell(u, why)
                end
            end
        end
        return true
    end
    function D.tick(u: any, now: number)
        local x = other(u)
        if x and (now > u.deal.untilAt or not u.player or not x.player or u.index ~= 0 or x.index ~= 0 or u.ready or x.ready) then
            stop(u, "Trao đổi đã đóng")
        end
    end
    -- What this pilot may see: both cores in full, their own answer, nothing else.
    function D.view(u: any, now: number): any
        local s = u.deal
        if not s then
            return nil
        end
        local side = if s.users[1] == u then 1 else 2
        return {
            rev = s.rev,
            phase = s.phase,
            name = other(u).player and other(u).player.DisplayName or "",
            mine = s.offer[side],
            theirs = s.offer[3 - side],
            yes = s.ok[side] == true,
            wait = math.max(0, math.ceil(s.readyAt - now)),
        }
    end
    return D
end
