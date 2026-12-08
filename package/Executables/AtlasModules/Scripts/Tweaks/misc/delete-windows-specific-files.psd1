@{
    OnUpgrade   = 'Skip'
    OnRebase    = 'Run'
    Name        = 'Delete Windows-version Specific Tweaks'
    Description = 'Removes the AtlasDesktop launchers that only apply to another Windows version. Windows 11 has features Windows 10 lacks, such as Snap Layouts, Gallery, Home and Dynamic Lighting, and Windows 10 has ones Windows 11 lacks, such as the Alt-Tab and This PC folder flyouts. It only changes Atlas''s own desktop folder, never Windows files.'
    # Every architecture: the version split applies to both, so this can't be gated to
    # ARM64 or Windows 10 would keep the Windows 11-only folders.
    Script      = 'delete-windows-specific-files.ps1'
}
