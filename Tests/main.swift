import Foundation
import CryptoKit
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
print(n, "passed in total")
