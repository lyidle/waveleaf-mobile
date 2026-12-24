package app.waveleaf.mobile.data

import java.time.LocalDate
import kotlin.test.*

class PeriodTest {
    @Test
    fun inclusiveCalendarWindows() {
        val january = LocalDate.of(2024, 1, 1)
        assertEquals(january, Period.Year.start(january))
        assertEquals(LocalDate.of(2023, 12, 26), Period.Week.start(january))
        assertEquals(LocalDate.of(2023, 12, 3), Period.Month.start(january))
        assertNull(Period.All.start(january))
        assertEquals(january, Period.Year.start(LocalDate.of(2024, 12, 31)))
        assertEquals(LocalDate.of(2024, 2, 29), Period.Week.start(LocalDate.of(2024, 3, 6)))
    }
}
