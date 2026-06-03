/**
 * Money helpers. All monetary values move through the system as integer cents.
 * Formatting happens only at the edges (display).
 */

export function formatCents(cents: number, currency = 'USD'): string {
  return new Intl.NumberFormat('en-US', {
    style: 'currency',
    currency,
  }).format(cents / 100)
}

/** Compact form for axis labels etc., e.g. $1.2K, $3.4M. */
export function formatCentsCompact(cents: number, currency = 'USD'): string {
  return new Intl.NumberFormat('en-US', {
    style: 'currency',
    currency,
    notation: 'compact',
    maximumFractionDigits: 1,
  }).format(cents / 100)
}

export function formatPercent(fraction: number, digits = 2): string {
  const sign = fraction > 0 ? '+' : ''
  return `${sign}${(fraction * 100).toFixed(digits)}%`
}

/** Plain dollars (number) -> cents (integer). */
export function toCents(dollars: number): number {
  return Math.round(dollars * 100)
}
