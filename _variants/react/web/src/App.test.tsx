import { render, screen } from '@testing-library/react'
import { describe, it, expect } from 'vitest'
import App from './App'

describe('App', () => {
  it('renders the project name', () => {
    render(<App />)
    expect(screen.getByText('__PROJECT__')).toBeDefined()
  })
})
