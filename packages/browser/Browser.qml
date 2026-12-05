import QtQuick 2.12
import HelloOS.UI 1.0

// Browser: a small HTML browser built on Qt's rich-text engine (no web engine / JavaScript yet).
// It fetches pages with XMLHttpRequest and shows them as rich text; the URL and HTML helpers live in the framework (WebUtil.js). Links, Back / Next / Reload and an address bar work; images are shown as their alt text for now.
// Typing a word or phrase instead of an address searches (DuckDuckGo's plain-HTML page). Needs a keyboard.
Rectangle {
    id: root
    property bool lightScreen: true     // SystemUI themes its icons black/white from this
    property string title: "Browser"
    color: Style.lightBackground

    property var history: []
    property int pos: -1
    property string current: ""
    property string pageTitle: ""
    property string html: ""
    property string notice: "Type a web address or search terms above."
    property bool loading: false
    property int token: 0

    // ---------- loading / history ----------
    function load(url) {
        current = url; addr.text = url; loading = true; notice = ""
        var my = ++token
        var xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== 4 || my !== token) return
            loading = false
            if (xhr.status >= 200 && xhr.status < 300) {
                var ct = xhr.getResponseHeader("Content-Type") || "", src = xhr.responseText
                if (/html|xml/i.test(ct) || /^\s*<(!doctype|html)/i.test(src)) {
                    pageTitle = WebUtil.titleOf(src); html = WebUtil.clean(src, url)
                } else if (/^text\//i.test(ct)) {
                    pageTitle = ""; html = "<pre>" + WebUtil.escapeHtml(src.substring(0, 300000)) + "</pre>"
                } else { html = ""; notice = "This kind of content can't be shown here (" + ct + ")." }
            } else {
                html = ""; pageTitle = ""
                notice = "Can't load " + url + (xhr.status ? "\n(HTTP " + xhr.status + ")" : "\nCheck the network connection.")
            }
            flick.contentY = 0
        }
        xhr.open("GET", url)
        xhr.send()
    }
    function navigate(url) {
        if (url === "") return
        history = history.slice(0, pos + 1); history.push(url); pos = history.length - 1
        load(url)
    }
    function go(input) { navigate(WebUtil.normalize(input)) }
    function back()    { if (pos > 0) { pos--; load(history[pos]) } }
    function forward() { if (pos < history.length - 1) { pos++; load(history[pos]) } }
    function handleBack() { if (pos > 0) { back(); return true } return false }

    TitleBar { id: tb; text: root.pageTitle !== "" ? root.pageTitle : root.title }

    // toolbar: Back / Next / Reload + address bar
    Rectangle {
        id: bar
        anchors { top: tb.bottom; left: parent.left; right: parent.right }
        height: 56; color: "#d6d6d6"
        Row {
            x: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 6
            TextButton { width: 62; text: "Back";   enabled: root.pos > 0;                        onClicked: root.back() }
            TextButton { width: 62; text: "Next";   enabled: root.pos < root.history.length - 1; onClicked: root.forward() }
            TextButton { width: 76; text: "Reload"; enabled: root.current !== "";                onClicked: root.load(root.current) }
        }
        Rectangle {
            x: 216; width: parent.width - 222; height: 40; anchors.verticalCenter: parent.verticalCenter
            radius: 5; color: "white"; border.color: addr.activeFocus ? Style.accent : "#999"
            TextInput {
                id: addr
                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                verticalAlignment: TextInput.AlignVCenter
                font.pixelSize: 18; color: "#111"; clip: true; selectByMouse: true
                inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoPredictiveText
                onAccepted: { root.go(text); focus = false }
            }
        }
    }
    Rectangle {                      // loading bar
        anchors { top: bar.bottom; left: parent.left }
        height: 3; color: Style.accent; visible: root.loading
        SequentialAnimation on width { running: root.loading; loops: Animation.Infinite
            NumberAnimation { from: 40; to: 480; duration: 900; easing.type: Easing.InOutQuad } }
    }

    Flickable {
        id: flick
        anchors { top: bar.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true; contentWidth: width; contentHeight: pageText.height + 32
        Text {
            id: pageText
            x: 14; y: 14; width: flick.width - 28
            text: root.html !== "" ? root.html : root.notice
            textFormat: root.html !== "" ? Text.RichText : Text.PlainText
            wrapMode: Text.Wrap; font.pixelSize: 18; color: root.html !== "" ? "#222" : "#777"
            onLinkActivated: { var u = WebUtil.resolve(root.current, link); if (/^https?:/i.test(u)) root.navigate(u) }
        }
    }
}
