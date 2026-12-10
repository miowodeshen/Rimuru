local L = require "rimuru_locale"
local Layout = {}

Layout.ART_OFFSET_X = 1
Layout.DEFAULT_BOUNDS = {
    -- These are world axes. With the fixed heading-0 palace camera, screen
    -- directions map as: visual top/bottom = world min/max X and visual
    -- left/right = world min/max Z.
    left = -7.759,
    right = 12.018,
    top = 14.951,
    bottom = -14.952,
}

function Layout.CopyBounds(bounds)
    bounds = bounds or Layout.DEFAULT_BOUNDS
    return {
        left = bounds.left,
        right = bounds.right,
        top = bounds.top,
        bottom = bounds.bottom,
    }
end

function Layout.ValidateBounds(left, right, top, bottom)
    left = tonumber(left)
    right = tonumber(right)
    top = tonumber(top)
    bottom = tonumber(bottom)
    if left == nil or right == nil or top == nil or bottom == nil
        or left >= right or bottom >= top
        or left < -40 or right > 40 or bottom < -30 or top > 30 then
        return nil
    end
    return { left = left, right = right, top = top, bottom = bottom }
end

function Layout.FormatBounds(bounds)
    return string.format(L("视觉左 %.3f｜视觉右 %.3f｜视觉上 %.3f｜视觉下 %.3f"),
        bounds.bottom, bounds.top, bounds.left, bounds.right)
end

function Layout.SetVisualEdge(bounds, edge, relative_x, relative_z)
    local candidate = Layout.CopyBounds(bounds)
    if edge == "left" then
        candidate.bottom = relative_z
    elseif edge == "right" then
        candidate.top = relative_z
    elseif edge == "top" then
        candidate.left = relative_x
    elseif edge == "bottom" then
        candidate.right = relative_x
    else
        return nil
    end
    return Layout.ValidateBounds(candidate.left, candidate.right,
        candidate.top, candidate.bottom)
end

function Layout.GetVisualBottomCenter(bounds, inset)
    bounds = bounds or Layout.DEFAULT_BOUNDS
    return bounds.right - (inset or 1.5), (bounds.top + bounds.bottom) * .5
end

return Layout
