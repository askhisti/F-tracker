import type { ReactNode } from 'react'
import styles from './Button.module.css'

type Variant = 'primary' | 'quiet'

interface Props {
  children: ReactNode
  onClick?: () => void
  variant?: Variant
  disabled?: boolean
  type?: 'button' | 'submit'
  testId?: string
  ariaLabel?: string
  /** Stretches the button to fill its container's width. Content-width by
   * default — only the screen's single primary action opts in. */
  fullWidth?: boolean
}

function variantClass(variant: Variant) {
  switch (variant) {
    case 'primary': return styles.primary
    case 'quiet': return styles.quiet
  }
}

/**
 * Chalk on iron. Neither variant is ever coloured — primary is
 * --action-bg/--action-text, quiet is a --border-strong hairline on
 * transparent. Disabled reads via reduced opacity, a not-allowed cursor
 * and the disabled attribute itself, not via colour alone.
 */
export function Button({
  children, onClick, variant = 'primary', disabled = false, type = 'button', testId, ariaLabel,
  fullWidth = false,
}: Props) {
  const className = fullWidth
    ? `${styles.button} ${variantClass(variant)} ${styles.fullWidth}`
    : `${styles.button} ${variantClass(variant)}`
  return (
    <button
      type={type}
      className={className}
      onClick={onClick}
      disabled={disabled}
      data-testid={testId}
      aria-label={ariaLabel}
    >
      {children}
    </button>
  )
}
