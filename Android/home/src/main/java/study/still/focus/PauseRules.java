package study.still.focus;

import java.util.Set;

// The only decision is whether to show Still Study's own, dismissible pause screen.
final class PauseRules {
    static boolean applies(boolean enabled, boolean duringSession, String mode,
            Set<String> selected, String opened, boolean essential, boolean launchable, boolean system) {
        if (!enabled || !duringSession || opened == null || essential || !launchable) return false;
        if ("study".equals(mode)) return selected.contains(opened);
        if ("essential".equals(mode)) return !system && !selected.contains(opened);
        return false;
    }
}
