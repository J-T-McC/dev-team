// The boards' tab when it has a window of its own. You give it one by hand: Orca tells nobody a tab's id, so a plugin can't.
import { orca } from './machines'

/** The file Orca shows the boards for. A window is named after the tab in front. */
export const TAB = 'dev-team boards'
type Listed = { windowKey: string; kind: string; title: string; live: boolean }

/** The window with the boards in front, or nothing. */
export async function boardsWindow(): Promise<string> {
  const { windows } = (await orca(['window', 'list'], 10_000)) as { windows: Listed[] }
  return windows.find((w) => w.kind === 'tab' && w.live && w.title.split(/[\\/]/).at(-1) === TAB)?.windowKey ?? ''
}
export const showWindow = (key: string): Promise<unknown> => orca(['window', 'focus', key], 10_000)
