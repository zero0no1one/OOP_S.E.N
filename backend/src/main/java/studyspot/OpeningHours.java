package studyspot;

record OpeningHours(int opensMinute, int closesMinute, boolean allDay, int legacyOpens, int legacyCloses) {
    static OpeningHours from(Integer opens, Integer closes, Integer opensMinute, Integer closesMinute, Boolean allDay) {
        boolean minuteInput = opensMinute != null || closesMinute != null;
        if (minuteInput && (opensMinute == null || closesMinute == null)) throw new IllegalArgumentException("Choose both opening and closing times.");
        if (!minuteInput && (opens == null || closes == null || opens < 0 || closes > 24 || opens >= closes))
            throw new IllegalArgumentException("Closing time must be after opening time.");
        int start = minuteInput ? opensMinute : opens * 60;
        int end = minuteInput ? closesMinute : closes * 60 % 1440;
        boolean fullDay = Boolean.TRUE.equals(allDay) || (!minuteInput && opens == 0 && closes == 24);
        if (start < 0 || start > 1439 || end < 0 || end > 1439 || (!fullDay && start == end))
            throw new IllegalArgumentException("Choose different times or enable Open 24 hours.");
        // Older clients cannot express overnight hours. A full-day envelope keeps their JSON valid.
        boolean envelope = fullDay || end <= start;
        return new OpeningHours(start, end, fullDay, envelope ? 0 : start / 60, envelope ? 24 : (end + 59) / 60);
    }
}
