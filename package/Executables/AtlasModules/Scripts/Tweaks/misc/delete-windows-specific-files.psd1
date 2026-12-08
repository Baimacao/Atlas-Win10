@{
    # No OnUpgrade: the cleanup is idempotent and only removes AtlasDesktop launchers
    # that don't apply to this Windows version, so it has to run on every route. With
    # OnUpgrade = 'Skip' a Reapply left the Windows 11-only folders on Windows 10,
    # because the copy that ran during the first Fresh attempt had nothing to remove
    # yet and the later Reapply skipped it.
    Name        = 'Delete Windows-version Specific Tweaks'
    Description = 'Removes the AtlasDesktop launchers that only apply to another Windows version. Windows 11 has features Windows 10 lacks, such as Snap Layouts, Gallery, Home and Dynamic Lighting, and Windows 10 has ones Windows 11 lacks, such as the Alt-Tab and This PC folder flyouts. It only changes Atlas''s own desktop folder, never Windows files.'
    Script      = 'delete-windows-specific-files.ps1'
}
