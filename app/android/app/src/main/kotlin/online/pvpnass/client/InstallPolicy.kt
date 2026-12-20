package online.pvpnass.client

internal object InstallPolicy {
    private val knownInteractive = setOf("xiaomi", "redmi", "poco")

    fun preferConfirmation(manufacturer: String, brand: String, sdk: Int, canAutoUpdate: Boolean): Boolean =
        sdk < 31 || !canAutoUpdate || manufacturer.trim().lowercase() in knownInteractive ||
            brand.trim().lowercase() in knownInteractive

    // Резервный путь доступен на любой марке и только один раз.
    fun offerSystemInstaller(verified: Boolean, prompted: Boolean, external: Boolean): Boolean =
        verified && !prompted && !external
}
