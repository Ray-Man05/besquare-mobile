import type { ComputedRef } from 'vue'
import { useIsSlideActive, useNav, useSlideContext } from '@slidev/client'
import { computed, getCurrentInstance, onUnmounted, ref, watch } from 'vue'

/** Ease in and out with zero velocity and acceleration at both ends. */
export const smooth = (t: number) => t * t * t * (t * (t * 6 - 15) + 10)

const reduced = typeof window !== 'undefined' && window.matchMedia?.('(prefers-reduced-motion: reduce)').matches

/** One state per component, so that a chart and its tweens enter and reset at the same moment. */
const states = new WeakMap<object, { step: ComputedRef<number>, live: ComputedRef<boolean>, focus: ComputedRef<number> }>()

/**
 * `step` is -1 until the slide is on screen, then the slide's click count, so every
 * component animates in from its hidden state and advances with the clicks.
 * `live` is false in overview, presenter preview and export, where nothing animates.
 * `focus` is `step` for the drawings that dim what is not being talked about: 0, nothing dimmed, on a page printed once.
 */
export function useStep() {
  const component = getCurrentInstance()!
  const known = states.get(component)
  if (known)
    return known
  const { $clicks, $renderContext } = useSlideContext()
  const active = useIsSlideActive()
  const { isPrintMode, isPrintWithClicks } = useNav()
  const live = computed(() => !reduced && !isPrintMode.value && ['slide', 'presenter'].includes($renderContext.value))
  const entered = ref(false)
  let timer: ReturnType<typeof setTimeout> | undefined
  watch(active, (on) => {
    clearTimeout(timer)
    // back before the reset below: start over
    if (on)
      entered.value = false
    // enter one frame late so the hidden state is painted; reset only after the slide has faded out
    timer = setTimeout(() => { entered.value = on }, on ? 60 : 700)
  }, { immediate: true })
  onUnmounted(() => clearTimeout(timer))
  const step = computed(() => (live.value && !entered.value ? -1 : $clicks.value))
  const focus = computed(() => (isPrintMode.value && !isPrintWithClicks.value ? 0 : step.value))
  states.set(component, { step, live, focus })
  return { step, live, focus }
}

/** Seconds since `on()` turned true, ticking every frame until it turns false. */
export function useClock(on: () => boolean) {
  const t = ref(0)
  let raf = 0
  watch(on, (running) => {
    cancelAnimationFrame(raf)
    if (!running)
      return
    t.value = 0
    const start = performance.now()
    const tick = (now: number) => {
      t.value = Math.max(0, now - start) / 1000
      raf = requestAnimationFrame(tick)
    }
    raf = requestAnimationFrame(tick)
  }, { immediate: true })
  onUnmounted(() => cancelAnimationFrame(raf))
  return t
}

interface TweenOptions {
  /** duration of one element, ms */
  ms?: number
  /** delay added per element, ms */
  stagger?: number
  /** numbers per element when the array is a flat list of tuples */
  group?: number
  delay?: number
}

/** Follow `target()` with eased motion. Arrays are tweened element by element, optionally staggered. */
export function useTween(target: () => number[], { ms = 800, stagger = 0, group = 1, delay = 0 }: TweenOptions = {}) {
  const { step, live } = useStep()
  const value = ref(target().slice())
  let from: number[] = []
  let to: number[] = []
  let start = 0
  let raf = 0

  function frame(now: number) {
    const t = now - start - delay
    let done = true
    value.value = to.map((b, i) => {
      const p = Math.min(1, Math.max(0, (t - Math.floor(i / group) * stagger) / ms))
      if (p < 1)
        done = false
      const a = from[i] ?? b
      return a + (b - a) * smooth(p)
    })
    if (!done)
      raf = requestAnimationFrame(frame)
  }

  watch(target, (next) => {
    cancelAnimationFrame(raf)
    // off screen there is nothing to play: go straight to the hidden state
    if (!live.value || step.value < 0) {
      value.value = next.slice()
      return
    }
    from = value.value.slice()
    to = next.slice()
    start = performance.now()
    raf = requestAnimationFrame(frame)
  })
  onUnmounted(() => cancelAnimationFrame(raf))
  return value
}

/** Scalar version of `useTween`. */
export function useTweenValue(target: () => number, options: TweenOptions = {}) {
  const v = useTween(() => [target()], options)
  return computed(() => v.value[0])
}
