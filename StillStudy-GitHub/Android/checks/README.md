# Android logic checks

With a JDK 17 installation, open a terminal in the Android directory.

```sh
javac -d build/checks app/src/main/java/study/still/focus/Clockwork.java app/src/main/java/study/still/focus/PauseRules.java checks/ClockTest.java checks/PauseRulesTest.java
java -cp build/checks study.still.focus.ClockTest
java -cp build/checks study.still.focus.PauseRulesTest
```

These checks exercise the scheduling calculations and profile decisions in isolation. They do not exercise the operating system. Run the real-device checklist in `docs/Google-Play.md` before distributing a build.
