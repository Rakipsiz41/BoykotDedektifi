import Foundation

enum CategoryIcon {
    static func symbol(for categoryID: String) -> String {
        switch categoryID {
        case "otomotiv-1": return "car.fill"
        case "giyim-2": return "tshirt.fill"
        case "kahve-3": return "cup.and.saucer.fill"
        case "isletme-4": return "briefcase.fill"
        case "kozmetik-5": return "sparkles"
        case "icecek-6": return "drop.fill"
        case "enerji-7": return "bolt.fill"
        case "medya-eglence-8": return "play.rectangle.fill"
        case "moda-9": return "bag.fill"
        case "finans-10": return "banknote.fill"
        case "yiyecek-11": return "fork.knife"
        case "saglik-12": return "cross.case.fill"
        case "temizlik-urunleri-13": return "drop.fill"
        case "sigorta-14": return "shield.fill"
        case "luks-15": return "diamond.fill"
        case "uretici-firma-16": return "building.2.fill"
        case "ilaclar-17": return "pills.fill"
        case "supermarket-19": return "cart.fill"
        case "teknoloji-20": return "desktopcomputer"
        case "silah-21": return "shield.fill"
        case "kisisel-bakim-25": return "heart.fill"
        case "konaklama-26": return "bed.double.fill"
        case "oyuncak-27": return "gamecontroller.fill"
        case "hurma-28": return "leaf.fill"
        case "kirtasiye-29": return "pencil"
        default: return "tag.fill"
        }
    }
}
