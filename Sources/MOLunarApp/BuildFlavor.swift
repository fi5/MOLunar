import Foundation

/// 构建风味：默认（GitHub 开源版）保留在线更新能力；
/// 使用 `OFFLINE_BUILD=1 ./scripts/build_app.sh` 编译时定义 `OFFLINE_BUILD`，
/// 得到完全离线版（无任何网络请求：不检查软件更新、不拉取节假日、不跳转外部网址）。
enum BuildFlavor {
    #if OFFLINE_BUILD
    static let isOffline = true
    #else
    static let isOffline = false
    #endif
}
