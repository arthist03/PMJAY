import { NavLink, useLocation } from 'react-router-dom';
import { LayoutDashboard, Users, MessageSquare, Settings, LogOut, PlusSquare, Smartphone } from 'lucide-react';
import { useAuth } from '../hooks/useAuth';
import '../styles/global.css'; // Make sure styles are loaded if not already

const Sidebar = () => {
  const { logout, user } = useAuth();
  const location = useLocation();

  const navItems = [
    { path: '/dashboard', label: 'Dashboard', icon: LayoutDashboard },
    { path: '/users', label: 'Users', icon: Users },
    { path: '/feedback', label: 'Feedback', icon: MessageSquare },
    { path: '/app-updates', label: 'App Updates', icon: Smartphone },
    { path: '/settings', label: 'Settings', icon: Settings },
  ];

  return (
    <aside className="sidebar">
      <div className="sidebar-header">
        <div className="logo-container">
          {/* 1. App Icon */}
          <img
            src={`${import.meta.env.BASE_URL}icon.png`}
            alt="App Logo"
            style={{ width: 32, height: 32, objectFit: 'contain', borderRadius: 8 }}
          />

          {/* 2. Text */}
          <div style={{ flex: 1 }}>
            <h1 className="brand-name">Find N Claim</h1>
            <p className="brand-subtitle">Admin Panel</p>
          </div>

          {/* 3. AIIMS Logo */}
          <img
            src={`${import.meta.env.BASE_URL}aiims_logo.png`}
            alt="AIIMS Logo"
            style={{ width: 36, height: 36, objectFit: 'contain', borderRadius: 18 }}
            onError={(e) => { e.target.style.display = 'none'; }}
          />
        </div>
      </div>

      <nav className="sidebar-nav">
        {navItems.map((item) => {
          const Icon = item.icon;
          const isActive = location.pathname === item.path;
          return (
            <NavLink
              key={item.path}
              to={item.path}
              className={`nav-item ${isActive ? 'active' : ''}`}
            >
              <Icon size={20} />
              <span>{item.label}</span>
            </NavLink>
          );
        })}
      </nav>

      <div className="sidebar-footer">
        <div className="admin-info">
          <p className="admin-email" title={user?.email}>{user?.email}</p>
        </div>
        <button onClick={logout} className="logout-btn">
          <LogOut size={18} />
          <span>Log Out</span>
        </button>
      </div>

      <style>{`
        .sidebar {
          width: var(--sidebar-width);
          background-color: var(--sidebar-bg);
          height: 100vh;
          position: fixed;
          left: 0;
          top: 0;
          display: flex;
          flex-direction: column;
          color: white;
          z-index: 1000;
        }

        .sidebar-header {
          padding: var(--spacing-xl);
          border-bottom: 1px solid rgba(255, 255, 255, 0.1);
        }

        .logo-container {
          display: flex;
          align-items: center;
          gap: var(--spacing-sm);
        }

        .brand-name {
          font-size: 1.25rem;
          margin: 0;
          line-height: 1.2;
          color: white;
          white-space: nowrap;
        }

        .brand-subtitle {
          font-size: 0.875rem;
          color: rgba(255, 255, 255, 0.6);
          margin: 0;
        }

        .sidebar-nav {
          flex: 1;
          padding: var(--spacing-lg) var(--spacing-md);
          display: flex;
          flex-direction: column;
          gap: var(--spacing-xs);
        }

        .nav-item {
          display: flex;
          align-items: center;
          gap: var(--spacing-md);
          padding: var(--spacing-md);
          border-radius: var(--radius-md);
          color: rgba(255, 255, 255, 0.6);
          transition: all 0.2s;
          text-decoration: none;
        }

        .nav-item:hover {
          color: white;
          background-color: rgba(255, 255, 255, 0.05);
        }

        .nav-item.active {
          background-color: var(--primary-blue);
          color: white;
        }

        .sidebar-footer {
          padding: var(--spacing-lg);
          border-top: 1px solid rgba(255, 255, 255, 0.1);
          background-color: rgba(0, 0, 0, 0.2);
        }

        .admin-email {
          font-size: 0.875rem;
          color: rgba(255, 255, 255, 0.8);
          margin-bottom: var(--spacing-md);
          white-space: nowrap;
          overflow: hidden;
          text-overflow: ellipsis;
        }

        .logout-btn {
          width: 100%;
          display: flex;
          align-items: center;
          gap: var(--spacing-sm);
          background: transparent;
          border: 1px solid rgba(255, 255, 255, 0.2);
          color: white;
          padding: var(--spacing-sm) var(--spacing-md);
          border-radius: var(--radius-md);
          transition: all 0.2s;
        }

        .logout-btn:hover {
          background-color: rgba(255, 255, 255, 0.1);
          border-color: white;
        }

        @media (max-width: 768px) {
          .sidebar {
            transform: translateX(-100%);
            transition: transform 0.3s ease;
          }
          .sidebar.open {
            transform: translateX(0);
          }
        }
      `}</style>
    </aside >
  );
};

export default Sidebar;
