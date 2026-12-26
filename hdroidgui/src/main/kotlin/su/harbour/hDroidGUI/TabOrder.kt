package su.harbour.hDroidGUI

/** Tab positions are 1-based at the Harbour boundary. */
internal object TabOrder {
    fun <T : Any> move(pages: MutableList<T>, from: Int, to: Int, selected: Int): Int {
        if (from !in pages.indices || to !in pages.indices || selected !in 1..pages.size) return selected
        val active = pages[selected - 1]
        val page = pages.removeAt(from)
        pages.add(to, page)
        return pages.indexOf(active) + 1
    }
}
