import Foundation
import CryptoKit
import Carbon.HIToolbox
var n=0; func ck(_ c:Bool,_ m:String){ n+=1; print(c ? "ok  ":"FAIL",m); if !c {exit(1)} }
let f=URL(fileURLWithPath:NSTemporaryDirectory()).appendingPathComponent("h-\(UUID()).enc"); let k=SymmetricKey(size:.bits256)
var h=HistoryStore(file:f,key:k)
ck(h.items.isEmpty,"starts empty"); h.add("SECRET-marker"); h.add("  \n"); h.add("বাংলা 🎉"); 
ck(h.items==["বাংলা 🎉","SECRET-marker"],"order, blanks skipped"); h.add("SECRET-marker"); ck(h.items==["SECRET-marker","বাংলা 🎉"],"duplicate moves to top")
let raw=try! Data(contentsOf:f); ck(raw.range(of:Data("SECRET".utf8))==nil,"no plaintext on disk")
ck((try! FileManager.default.attributesOfItem(atPath:f.path)[.posixPermissions] as! NSNumber).intValue==0o600,"mode 600")
ck(HistoryStore(file:f,key:k).items==h.items,"reload"); ck(HistoryStore(file:f,key:SymmetricKey(size:.bits256)).items.isEmpty,"wrong key rejected")
var bad=raw; bad[bad.count/2]^=1; try! bad.write(to:f); ck(HistoryStore(file:f,key:k).items.isEmpty,"tampering rejected")
for i in 0..<100{h.add("i\(i)")}; ck(h.items.count==30 && h.items[0]=="i99","capped at 30"); h.add(String(repeating:"x",count:200_001)); ck(h.items[0]=="i99","oversize skipped")
h.remove("i99"); ck(HistoryStore(file:f,key:k).items[0]=="i98","delete persists"); h.clear(); ck(h.items.isEmpty && !FileManager.default.fileExists(atPath:f.path),"clear removes file")
var m=HistoryStore(file:f,key:nil); m.add("a"); ck(m.items==["a"] && !FileManager.default.fileExists(atPath:f.path),"no key: memory only"); print(n,"passed")

var s = HistoryStore(file: f, key: nil); s.add("old"); s.startSaving(key: k)
ck(s.isPersistent && HistoryStore(file: f, key: k).items == ["old"], "turning saving on writes current items")
var t = HistoryStore(file: f, key: nil); t.add("new"); t.startSaving(key: k)
ck(t.items == ["new", "old"] && HistoryStore(file: f, key: k).items == t.items, "turning saving on keeps earlier saved items")
t.stopSaving()
ck(!t.isPersistent && t.items == ["new", "old"] && !FileManager.default.fileExists(atPath: f.path), "turning saving off deletes the file, keeps the list")
t.add("later"); ck(!FileManager.default.fileExists(atPath: f.path), "nothing written while off")

ck(UpdateChecker.isNewer("v1.1", than: "1.0"), "newer minor")
ck(UpdateChecker.isNewer("v1.10", than: "1.9"), "compares numbers, not text")
ck(UpdateChecker.isNewer("1.0.1", than: "1.0"), "newer patch")
ck(!UpdateChecker.isNewer("v1.0.0", than: "1.0"), "same version, different length")
ck(!UpdateChecker.isNewer("v0.9", than: "1.0"), "older ignored")
ck(!UpdateChecker.isNewer("v2.0-beta", than: "1.0") && !UpdateChecker.isNewer("", than: "1.0"), "malformed tag ignored")
let day: TimeInterval = 86_400, now = Date()
ck(UpdateChecker.isDue(last: nil, now: now), "never checked: due")
ck(!UpdateChecker.isDue(last: now - day / 2, now: now), "checked 12 h ago: not due")
ck(UpdateChecker.isDue(last: now - day, now: now), "checked 24 h ago: due")

ck(MenuLayout.folders(count: 30, size: 10) == [0..<10, 10..<20, 20..<30], "30 items: 1-10, 11-20, 21-30")
ck(MenuLayout.folders(count: 12, size: 10) == [0..<10, 10..<12], "last folder holds the rest")
ck(MenuLayout.folders(count: 0, size: 10).isEmpty, "no items, no folders")
ck(MenuLayout.folders(count: 2, size: 0) == [0..<1, 1..<2], "folder size is at least 1")
ck(MenuLayout.folderTitle(10..<20) == "11 - 20" && MenuLayout.folderTitle(30..<31) == "31", "folder titles")
ck(MenuLayout.itemTitle(" a\n\tb ", number: 3, maxLength: 40) == "3. a b", "title on one line, numbered")
ck(MenuLayout.itemTitle("abcdef", number: nil, maxLength: 3) == "abc…", "long title shortened")
ck(MenuLayout.clamp(0, to: 1...500) == 1 && MenuLayout.clamp(900, to: 1...500) == 500, "settings stay in range")

var limited = HistoryStore(file: f, key: k, limit: 5)
for i in 0..<8 { limited.add("n\(i)") }
ck(limited.items.count == 5 && limited.items[0] == "n7", "custom limit")
limited.setLimit(2)
ck(limited.items == ["n7", "n6"] && HistoryStore(file: f, key: k).items == ["n7", "n6"], "lower limit trims list and file")
limited.clear()

ck(Shortcut.standard.label == "⇧⌘V", "default shortcut")
ck(Shortcut.problem(keyCode: kVK_ANSI_V, modifiers: cmdKey | shiftKey) == nil, "default shortcut is allowed")
ck(Shortcut.problem(keyCode: kVK_ANSI_V, modifiers: cmdKey) != nil, "plain paste cannot be taken over")
ck(Shortcut.problem(keyCode: kVK_ANSI_C, modifiers: cmdKey) != nil, "plain copy cannot be taken over")
ck(Shortcut.problem(keyCode: kVK_ANSI_V, modifiers: shiftKey) != nil, "typing keys need a modifier")
ck(Shortcut.symbols(controlKey | optionKey | shiftKey | cmdKey) == "⌃⌥⇧⌘", "modifier order")
print(n, "passed in total")
