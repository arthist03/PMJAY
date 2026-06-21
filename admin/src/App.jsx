import { lazy, Suspense } from 'react';
import { HashRouter as Router, Routes, Route, Navigate } from 'react-router-dom';
import { Toaster } from 'react-hot-toast';
import { AuthProvider } from './hooks/useAuth';
import ProtectedRoute from './components/ProtectedRoute';

const Login = lazy(() => import('./pages/Login'));
const Dashboard = lazy(() => import('./pages/Dashboard'));
const Users = lazy(() => import('./pages/Users'));
const AIUsage = lazy(() => import('./pages/AIUsage'));
const Activity = lazy(() => import('./pages/Activity'));
const Feedback = lazy(() => import('./pages/Feedback'));
const Settings = lazy(() => import('./pages/Settings'));
const AppUpdates = lazy(() => import('./pages/AppUpdates'));
const Subscriptions = lazy(() => import('./pages/Subscriptions'));
const Newsletters = lazy(() => import('./pages/Newsletters'));

const RouteLoader = () => (
  <div className="unique-loader-container">
    <div className="master-loader">
      <div className="ring"></div>
      <div className="ring"></div>
      <div className="ring"></div>
      <div className="core"></div>
    </div>
    <div className="loading-text">Loading System</div>
  </div>
);

function App() {
  return (
    <AuthProvider>
      <Router future={{ v7_startTransition: true, v7_relativeSplatPath: true }}>
        <Suspense fallback={<RouteLoader />}>
          <Routes>
            <Route path="/login" element={<Login />} />

            <Route path="/dashboard" element={
              <ProtectedRoute>
                <Dashboard />
              </ProtectedRoute>
            } />

            <Route path="/users" element={
              <ProtectedRoute>
                <Users />
              </ProtectedRoute>
            } />

            <Route path="/ai-usage" element={
              <ProtectedRoute>
                <AIUsage />
              </ProtectedRoute>
            } />

            <Route path="/activity" element={
              <ProtectedRoute>
                <Activity />
              </ProtectedRoute>
            } />

            <Route path="/feedback" element={
              <ProtectedRoute>
                <Feedback />
              </ProtectedRoute>
            } />

            <Route path="/settings" element={
              <ProtectedRoute>
                <Settings />
              </ProtectedRoute>
            } />

            <Route path="/app-updates" element={
              <ProtectedRoute>
                <AppUpdates />
              </ProtectedRoute>
            } />

            <Route path="/subscriptions" element={
              <ProtectedRoute>
                <Subscriptions />
              </ProtectedRoute>
            } />

            <Route path="/newsletters" element={
              <ProtectedRoute>
                <Newsletters />
              </ProtectedRoute>
            } />

            <Route path="/" element={<Navigate to="/dashboard" replace />} />
            <Route path="*" element={<Navigate to="/dashboard" replace />} />
          </Routes>
        </Suspense>
      </Router>
      <Toaster position="top-right" />
    </AuthProvider>
  );
}

export default App;
