import '../styles/global.css';

const SkeletonLoader = ({ height = '1rem', width = '100%', borderRadius = '4px', count = 1, style = {} }) => {
    return (
        <div className="skeleton-container" style={{ width: '100%', ...style }}>
            {Array(count).fill(0).map((_, i) => (
                <div
                    key={i}
                    className="skeleton-pulse"
                    style={{
                        height,
                        width,
                        borderRadius,
                        marginBottom: i < count - 1 ? '0.5rem' : 0
                    }}
                />
            ))}
            <style>{`
        .skeleton-pulse {
          background-color: #E2E8F0;
          animation: pulse 1.5s ease-in-out infinite;
        }

        @keyframes pulse {
          0% { opacity: 1; }
          50% { opacity: 0.5; }
          100% { opacity: 1; }
        }
      `}</style>
        </div>
    );
};

export default SkeletonLoader;
