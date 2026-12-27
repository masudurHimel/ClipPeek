import Foundation

/// The only channel between ClipPeek and its network helper.
/// It takes no arguments, so ClipPeek has no way to hand the helper any clipboard text.
@objc protocol UpdateService {
    func latestTag(reply: @escaping (_ tag: String?, _ problem: String?) -> Void)
}
