import '@fontsource-variable/anek-latin/standard.css'
import '@fontsource-variable/anek-devanagari/standard.css'
import '@fontsource/kalam/700.css'
import './styles.css'
import { createRoot } from 'react-dom/client'
import App from './App'
createRoot(document.getElementById('root')!).render(<App />)

// Fetch the 3D tyre while the customer is still looking at the first screen
setTimeout(() => { import('./lib/tyre3d') }, 3000)
