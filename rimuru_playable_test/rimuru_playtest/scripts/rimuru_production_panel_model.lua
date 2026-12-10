local M={}
function M.Partition(data)
    local members,candidates={},{}
    for _,entry in ipairs(data.roster or {}) do
        local list=entry.here and members or candidates
        list[#list+1]=entry
    end
    return members,candidates
end
function M.Page(list,index,size)
    local total=math.max(1,math.ceil(#list/size))
    index=math.max(1,math.min(total,index or 1))
    local result={}
    for n=(index-1)*size+1,math.min(index*size,#list) do result[#result+1]=list[n] end
    return result,index,total
end
function M.Status(entry,sleeping)
    if entry.recovering then return "recovering" end
    if entry.failed then return "failed" end
    if entry.paused_terrain then return "terrain" end
    if entry.blocked then return "full" end
    return sleeping and "dormant" or "working"
end
function M.CanAssign(entry,count)
    return not entry.here and not entry.assigned and not entry.recovering and (count or 0)<5
end
function M.CanOpenBag(entry)
    return entry.here==true and not entry.recovering and not entry.failed
end
return M
