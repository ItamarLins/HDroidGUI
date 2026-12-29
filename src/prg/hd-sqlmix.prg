/* SQLMIX is available in every build. Native SDDs are selected by the Android build. */
REQUEST SQLMIX
#ifdef HDROID_SDDPG
REQUEST SDDPG
#endif
#ifdef HDROID_SDDMY
REQUEST SDDMY
#endif
#ifdef HDROID_SDDOCI
REQUEST SDDOCI
#endif
