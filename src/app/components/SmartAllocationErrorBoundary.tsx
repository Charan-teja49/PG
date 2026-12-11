import { Link } from 'react-router';

export default function SmartAllocationErrorBoundary() {
  return (
    <section
      role="alert"
      aria-labelledby="smart-allocation-error-title"
      className="mx-auto w-full max-w-2xl rounded-xl border border-[#F2C8B5] bg-[#FAF6EF] p-6 shadow-sm sm:p-8"
    >
      <h1
        id="smart-allocation-error-title"
        className="text-xl font-semibold text-gray-900 sm:text-2xl"
      >
        Smart Allocation could not open
      </h1>
      <p className="mt-3 text-sm leading-6 text-gray-600">
        Reload the page to try again, or return to your dashboard.
      </p>

      <div className="mt-6 flex flex-col gap-3 sm:flex-row">
        <button
          type="button"
          onClick={() => window.location.reload()}
          className="inline-flex min-h-11 items-center justify-center rounded-lg bg-[#B85138] px-4 py-2.5 text-sm font-medium text-white transition-colors hover:bg-[#92402C] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#B85138] focus-visible:ring-offset-2"
        >
          Reload page
        </button>
        <Link
          to="/admin"
          className="inline-flex min-h-11 items-center justify-center rounded-lg border border-[#F2C8B5] bg-white px-4 py-2.5 text-sm font-medium text-[#B85138] transition-colors hover:bg-[#FBE6DD] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#B85138] focus-visible:ring-offset-2"
        >
          Back to dashboard
        </Link>
      </div>
    </section>
  );
}
