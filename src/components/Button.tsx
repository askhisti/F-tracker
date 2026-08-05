import type { ReactNode } from 'react'
import styles from './Button.module.css'

type Variant = 'primary' | 'quiet'

interface Props {
  children: ReactNode
  onClick?: () => void
  variant?: Variant
  disabled?: boolean
  type?: 'button' | 'submit'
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
export function Button({ children, onClick, variant = 'primary', disabled = false, type = 'button' }: Props) {
  return (
    <button
      type={type}
      className={`${styles.button} ${variantClass(variant)}`}
      onClick={onClick}
      disabled={disabled}
    >
      {children}
    </button>
  )
}
