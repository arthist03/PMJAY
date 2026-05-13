import React from 'react';

class ErrorBoundary extends React.Component {
  constructor(props) {
    super(props);
    this.state = { hasError: false };
  }

  static getDerivedStateFromError() {
    return { hasError: true };
  }

  componentDidCatch(error, info) {
    console.error('Admin UI crashed:', error, info);
  }

  render() {
    if (this.state.hasError) {
      return (
        <div style={{ minHeight: '100vh', display: 'grid', placeItems: 'center', padding: '1.5rem' }}>
          <div style={{ maxWidth: 560, textAlign: 'center' }}>
            <h1 style={{ marginBottom: 8 }}>Something went wrong</h1>
            <p style={{ color: '#94A3B8' }}>
              The admin panel hit an unexpected error. Refresh the page once. If the issue continues,
              check browser console logs and verify Firebase config values.
            </p>
          </div>
        </div>
      );
    }

    return this.props.children;
  }
}

export default ErrorBoundary;
