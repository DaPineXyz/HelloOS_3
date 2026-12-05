.pragma library

// URL and HTML helpers for the Browser (and anything else that shows web text).
//   import HelloOS.UI 1.0   ...   WebUtil.resolve(base, "../a.html")

// Makes `ref` (a link found on page `base`) absolute.
function resolve(base, ref) {
    ref = String(ref).replace(/^\s+|\s+$/g, "")
    if (/^[a-z][a-z0-9+.\-]*:/i.test(ref)) return ref
    var m = /^([a-z][a-z0-9+.\-]*:)\/\/([^\/?#]*)([^?#]*)/i.exec(base)
    if (!m) return ref
    var origin = m[1] + "//" + m[2], path = m[3] !== "" ? m[3] : "/"
    if (ref.indexOf("//") === 0) return m[1] + ref
    if (ref === "" || ref.charAt(0) === "#") return String(base).split("#")[0]
    if (ref.charAt(0) === "/") return origin + ref
    if (ref.charAt(0) === "?") return origin + path + ref
    var parts = (path.substring(0, path.lastIndexOf("/") + 1) + ref).split("/"), out = []
    for (var i = 0; i < parts.length; ++i) {
        if (parts[i] === "..") { if (out.length > 1) out.pop() }
        else if (parts[i] !== ".") out.push(parts[i])
    }
    return origin + out.join("/")
}

// What the user typed in the address bar -> a URL (an address, or a web search for plain words).
function normalize(input) {
    var t = String(input).replace(/^\s+|\s+$/g, "")
    if (t === "") return ""
    if (/^[a-z][a-z0-9+.\-]*:\/\//i.test(t)) return t
    if (/^(localhost|\d+\.\d+\.\d+\.\d+)(:\d+)?([\/?#]|$)/i.test(t)) return "http://" + t
    if (t.indexOf(" ") >= 0 || t.indexOf(".") < 0) return "https://html.duckduckgo.com/html/?q=" + encodeURIComponent(t)
    return "https://" + t
}

// A web page -> something Qt's rich-text engine can show: no scripts/styles/forms/images (alt text is kept), absolute links.
function clean(src, base) {
    var t = src
    var body = /<body[^>]*>([\s\S]*)<\/body>/i.exec(t)
    if (body) t = body[1]
    t = t.replace(/<!--[\s\S]*?-->/g, "")
    var drop = ["script", "style", "noscript", "iframe", "svg", "template", "head", "form", "button", "select",
                "textarea", "object", "embed", "video", "audio", "canvas"]
    for (var i = 0; i < drop.length; ++i) t = t.replace(new RegExp("<" + drop[i] + "[\\s\\S]*?<\\/" + drop[i] + ">", "gi"), "")
    t = t.replace(/<(input|link|meta|source|track|base)\b[^>]*>/gi, "")
    t = t.replace(/<img\b[^>]*?\balt\s*=\s*"([^"]*)"[^>]*>/gi, "[$1]").replace(/<img\b[^>]*>/gi, "")
    t = t.replace(/\bhref\s*=\s*("([^"]*)"|'([^']*)')/gi, function(m, q, d, s) {
        var v = (d !== undefined ? d : s).replace(/&amp;/g, "&")
        return 'href="' + resolve(base, v).replace(/"/g, "%22") + '"'
    })
    if (t.length > 300000) t = t.substring(0, 300000) + "<p>[page truncated]</p>"
    return t
}

function titleOf(src) {
    var m = /<title[^>]*>([\s\S]*?)<\/title>/i.exec(src)
    return m ? m[1].replace(/&amp;/g, "&").replace(/\s+/g, " ").replace(/^\s+|\s+$/g, "") : ""
}

function escapeHtml(s) { return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;") }
