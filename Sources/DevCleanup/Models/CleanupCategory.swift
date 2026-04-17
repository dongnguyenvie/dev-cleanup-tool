import Foundation

enum CleanupCategory {
    static func allItems() -> [CleanupItem] {
        let home = NSHomeDirectory()

        return [
            // Docker
            CleanupItem(
                name: "Docker Build Cache",
                icon: "shippingbox",
                category: "Docker",
                shellCommand: "docker builder prune -af",
                description: "Removes all Docker build cache layers"
            ),
            CleanupItem(
                name: "Docker Dangling Images",
                icon: "shippingbox.fill",
                category: "Docker",
                shellCommand: "docker image prune -f",
                description: "Removes untagged dangling Docker images"
            ),
            CleanupItem(
                name: "Docker Unused Images",
                icon: "archivebox",
                category: "Docker",
                shellCommand: "docker image prune -af",
                description: "Removes all unused Docker images"
            ),

            // Node.js
            CleanupItem(
                name: "Yarn Cache",
                icon: "arrow.triangle.2.circlepath",
                category: "Node.js",
                paths: ["\(home)/Library/Caches/Yarn"],
                description: "Yarn package manager download cache"
            ),
            CleanupItem(
                name: "npm Cache",
                icon: "cube.box",
                category: "Node.js",
                paths: ["\(home)/.npm/_cacache"],
                description: "npm package manager cache directory"
            ),
            CleanupItem(
                name: "pnpm Cache",
                icon: "cube.box.fill",
                category: "Node.js",
                paths: ["\(home)/Library/Caches/pnpm"],
                description: "pnpm package manager cache directory"
            ),

            // iOS/Xcode
            CleanupItem(
                name: "iOS Simulator Data",
                icon: "iphone",
                category: "iOS/Xcode",
                shellCommand: "xcrun simctl erase all",
                description: "Erases all iOS simulator device data"
            ),
            CleanupItem(
                name: "Xcode DerivedData",
                icon: "hammer",
                category: "iOS/Xcode",
                paths: ["\(home)/Library/Developer/Xcode/DerivedData"],
                description: "Xcode build artifacts and intermediate files"
            ),
            CleanupItem(
                name: "Xcode Archives",
                icon: "archivebox.fill",
                category: "iOS/Xcode",
                paths: ["\(home)/Library/Developer/Xcode/Archives"],
                description: "Xcode app archives used for distribution"
            ),

            // Browser
            CleanupItem(
                name: "Google Chrome Cache",
                icon: "globe",
                category: "Browser",
                paths: ["\(home)/Library/Caches/Google"],
                description: "Google Chrome browser cache files"
            ),
            CleanupItem(
                name: "Playwright Browsers",
                icon: "theatermasks",
                category: "Browser",
                paths: ["\(home)/Library/Caches/ms-playwright"],
                description: "Playwright browser binaries for testing"
            ),
            CleanupItem(
                name: "Cypress Cache",
                icon: "testtube.2",
                category: "Browser",
                paths: ["\(home)/Library/Caches/Cypress"],
                description: "Cypress browser testing framework cache"
            ),

            // Python
            CleanupItem(
                name: "pip Cache",
                icon: "puzzlepiece",
                category: "Python",
                paths: ["\(home)/Library/Caches/pip"],
                description: "Python pip package manager download cache"
            ),

            // System
            CleanupItem(
                name: "Homebrew Cache",
                icon: "mug",
                category: "System",
                paths: ["\(home)/Library/Caches/Homebrew"],
                description: "Homebrew package manager download cache"
            )
        ]
    }
}
