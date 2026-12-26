package su.harbour.hDroidGUI

object TabOrderCheck {
    @JvmStatic fun main(args: Array<String>) {
        val pages = mutableListOf("A", "B", "C", "D")
        check(TabOrder.move(pages, 0, 2, 1) == 3)
        check(pages == listOf("B", "C", "A", "D"))
        check(TabOrder.move(pages, 3, 0, 2) == 3)
        check(pages == listOf("D", "B", "C", "A"))
        check(TabOrder.move(pages, 2, 0, 3) == 1)
        check(pages == listOf("C", "D", "B", "A"))
        check(TabOrder.move(pages, 8, 0, 1) == 1)
        check(pages == listOf("C", "D", "B", "A"))
        println("TabOrder: OK")
    }
}
